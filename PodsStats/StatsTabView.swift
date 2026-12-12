import Charts
import SwiftUI

private let reportViewport = "reportViewport"

enum ReportPeriod: String, CaseIterable, Identifiable {
    case week, month, quarter, year, all, custom
    var id: Self { self }
    var days: Int? {
        switch self {
        case .week: return 7
        case .month: return 30
        case .quarter: return 90
        case .year: return 365
        case .all, .custom: return nil
        }
    }

    var title: String {
        switch self {
        case .week: return L10n.text("近 7 天")
        case .month: return L10n.text("近 30 天")
        case .quarter: return L10n.text("近 90 天")
        case .year: return L10n.text("近一年")
        case .all: return L10n.text("全部")
        case .custom: return L10n.text("自定义")
        }
    }
}

struct StatsTabView: View {
    let combined: DeviceStats?
    let devices: [DeviceStats]
    let anchor: Date
    let revision: UUID?
    let coverageStart: Date?
    @Binding var selectedID: String
    let onRefresh: () async -> Void
    let openDataSource: () -> Void
    @State private var period = ReportPeriod.month
    @State private var from = Date()
    @State private var through = Date()
    @State private var report: ReportSnapshot?
    @State private var day: Day?
    @State private var showShare = false
    @State private var viewportHeight: CGFloat = 0
    @Namespace private var periodSelection
    @EnvironmentObject private var preferences: Preferences
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.dynamicTypeSize) private var typeSize
    private let engine = StatsEngine()
    private var localizedCalendar: Calendar {
        var calendar = engine.calendar
        calendar.locale = L10n.locale
        return calendar
    }

    private struct Day: Identifiable {
        let date: Date
        let stats: DeviceStats
        var id: Date { date }
    }

    private struct Request: Hashable {
        let device: String
        let range: Range<Date>
        let refresh: UUID?
        let period: ReportPeriod
        let coverageStart: Date?
    }

    private struct ReportSnapshot {
        let request: Request
        let current: DeviceStats
        let lifetime: DeviceStats
        let previous: Double?
        let share: Double
        let milestones: ListeningMilestones
    }

    var body: some View {
        let device = combined?.first == nil ? nil : devices.first { $0.id == selectedID } ?? combined
        let request = device.map {
            Request(device: $0.id, range: bounds(device: $0), refresh: revision, period: period, coverageStart: coverageStart)
        }
        return NavigationStack {
            ListeningPage(onRefresh: onRefresh, wallpaper: .report) {
                ListeningHeading(title: L10n.text("聆听报告")) {
                    HStack(spacing: 8) {
                        if report != nil {
                            Button { showShare = true } label: {
                                Image(systemName: "square.and.arrow.up")
                            }
                            .buttonStyle(ListeningCircleButtonStyle(size: 36, prominent: true))
                            .accessibilityLabel(L10n.text("分享报告"))
                        }
                        Button(action: openDataSource) {
                            Image(systemName: "arrow.down.circle")
                        }
                        .buttonStyle(ListeningCircleButtonStyle(size: 36))
                        .accessibilityLabel(L10n.text("数据来源"))

                        NavigationLink {
                            DiagnosticsView()
                        } label: {
                            Image(systemName: "stethoscope")
                        }
                        .buttonStyle(ListeningCircleButtonStyle(size: 36))
                        .accessibilityLabel(L10n.text("诊断与调试日志"))
                    }
                }
                leaderboardStrip
                if let first = combined?.first, let device, let request {
                    filters(device: device, earliest: first)
                    if let report {
                        let isUpdating = report.request != request
                        Group {
                            reportContent(report, isUpdating: isUpdating)
                        }
                        .disabled(isUpdating)
                    } else {
                        ProgressView()
                            .frame(maxWidth: .infinity, minHeight: 112)
                            .tint(ListeningTheme.accent)
                    }
                } else {
                    ListeningEmptyState(title: L10n.text("暂无统计"), symbol: "chart.bar", tint: ListeningTheme.mint)
                    Button(action: openDataSource) {
                        Label(L10n.text("数据来源"), systemImage: "square.and.arrow.down")
                    }
                    .listeningActionStyle(prominent: true)
                    ReportDestinations(combined: nil, devices: [], revision: revision)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .listeningBarBackground(for: .tabBar)
            .coordinateSpace(name: reportViewport)
            .background {
                GeometryReader { geometry in
                    Color.clear
                        .onAppear { viewportHeight = geometry.size.height }
                        .onChange(of: geometry.size.height) { viewportHeight = $0 }
                }
            }
            .task(id: request) {
                if let device, let request {
                    await load(device, request: request)
                } else {
                    report = nil
                }
            }
            .fullScreenCover(item: $day) { day in
                DayDetailView(stats: day.stats, date: day.date)
            }
            .sheet(isPresented: $showShare) {
                if let report {
                    ShareReportView(report: report.current, title: preferences.name(for: report.current),
                                    lifetime: report.lifetime)
                }
            }
        }
    }

    private func bounds(device: DeviceStats) -> Range<Date> {
        let calendar = engine.calendar
        let endDay = calendar.startOfDay(for: anchor)
        let end = calendar.date(byAdding: .day, value: 1, to: endDay)!
        if let days = period.days {
            return calendar.date(byAdding: .day, value: -days, to: end)!..<end
        }
        if period == .custom {
            return calendar.startOfDay(for: min(from, through))..<calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: max(from, through)))!
        }
        return calendar.startOfDay(for: device.first ?? anchor)..<max(device.last ?? end, calendar.startOfDay(for: device.first ?? anchor))
    }

    @MainActor
    private func load(_ device: DeviceStats, request: Request) async {
        guard report?.request != request else { return }
        let engine = self.engine
        let sourceDevices = devices
        let range = request.range
        let isAll = request.period == .all
        let days = dayCount(range)
        let worker = Task.detached(priority: .userInitiated) {
            let current = isAll ? device : engine.report(for: device, in: range)
            let prior: Double?
            if !isAll,
               let priorStart = engine.calendar.date(byAdding: .day, value: -days, to: range.lowerBound),
               request.coverageStart.map({ priorStart >= $0 }) ?? true {
                prior = engine.seconds(for: device, in: priorStart..<range.lowerBound)
            } else {
                prior = nil
            }
            let total = device.id.isEmpty ? 0 : sourceDevices.reduce(0) {
                $0 + (isAll ? $1.totalSeconds : engine.seconds(for: $1, in: range))
            }
            let milestones = ListeningMilestones(dailyTotals: current.library.dailyTotals)
            return (current, prior, total == 0 ? 0 : current.totalSeconds / total, milestones)
        }
        let (current, prior, fraction, milestones) = await worker.value
        guard !Task.isCancelled else { return }
        // 数据和筛选周期一起替换，避免计算时将新周期标在旧报告上。
        report = ReportSnapshot(request: request, current: current, lifetime: device,
                                previous: prior, share: fraction, milestones: milestones)
    }

    private func dayCount(_ range: Range<Date>) -> Int {
        let calendar = engine.calendar
        let last = calendar.startOfDay(for: range.upperBound.addingTimeInterval(-0.001))
        return max(1, (calendar.dateComponents([.day], from: range.lowerBound, to: last).day ?? 0) + 1)
    }

    @ViewBuilder
    private var leaderboardStrip: some View {
        NavigationLink {
            LeaderboardView(combined: combined)
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "trophy.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(ListeningTheme.amber)
                    .frame(width: 34, height: 34)
                    .background(ListeningTheme.amber.opacity(0.16), in: Circle())
                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.text("全球排行"))
                        .font(.subheadline.weight(.semibold))
                    Text(L10n.text("本周 · 查看榜单"))
                        .font(.caption)
                        .foregroundStyle(ListeningTheme.secondary)
                }
                Spacer()
                Text(L10n.text("加入排行"))
                    .font(.caption.weight(.bold))
                    .foregroundStyle(ListeningTheme.background)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(ListeningTheme.text, in: Capsule())
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .listeningGlassControl(tint: ListeningTheme.amber, interactive: true)
        }
        .buttonStyle(ListeningPressStyle())
    }

    private func filters(device: DeviceStats, earliest: Date) -> some View {
        let sortedDevices = devices.sorted { $0.totalSeconds > $1.totalSeconds }
        return VStack(alignment: .leading, spacing: 12) {
            // 横向可滚动设备切换胶囊栏（对齐参考图 6）
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    deviceSwitchChip(
                        id: "",
                        title: L10n.text("全部耳机"),
                        seconds: combined?.totalSeconds ?? 0,
                        device: combined,
                        selected: selectedID.isEmpty
                    )
                    ForEach(sortedDevices) { item in
                        deviceSwitchChip(
                            id: item.id,
                            title: preferences.name(for: item),
                            seconds: item.totalSeconds,
                            device: item,
                            selected: selectedID == item.id
                        )
                    }
                }
                .padding(.vertical, 2)
            }
            Divider()
            ScrollView(.horizontal, showsIndicators: false) {
                if #available(iOS 26, *), !reduceTransparency {
                    GlassEffectContainer(spacing: 6) {
                        periodButtons(device: device, earliest: earliest)
                    }
                    .padding(3)
                } else {
                    periodButtons(device: device, earliest: earliest)
                }
            }
            if period == .custom {
                let minDay = engine.calendar.startOfDay(for: earliest)
                let maxDay = max(minDay, engine.calendar.startOfDay(for: anchor))
                DatePicker(L10n.text("起始日期"), selection: $from, in: minDay...maxDay, displayedComponents: .date)
                    .onChange(of: from) { if $0 > through { through = $0 } }
                DatePicker(L10n.text("结束日期"), selection: $through, in: minDay...maxDay, displayedComponents: .date)
                    .onChange(of: through) { if $0 < from { from = $0 } }
            }
        }
        .listeningPanel()
    }

    private func deviceSwitchChip(id: String, title: String, seconds: Double, device: DeviceStats?, selected: Bool) -> some View {
        Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            selectedID = id
        } label: {
            HStack(spacing: 8) {
                if let device, !id.isEmpty {
                    HeadphoneIcon(device: device, model: preferences.model(for: device), size: 16,
                                  appearance: preferences.appearance(device))
                } else {
                    Image(systemName: "headphones")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(selected ? ListeningTheme.accent : ListeningTheme.secondary)
                }
                VStack(alignment: .leading, spacing: 1) {
                    Text(title)
                        .font(.caption.weight(.semibold))
                        .lineLimit(1)
                    Text(Fmt.hm(seconds))
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(ListeningTheme.secondary)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .listeningGlassControl(tint: ListeningTheme.accent, selected: selected, interactive: true)
        }
        .buttonStyle(ListeningPressStyle())
    }

    private func periodButtons(device: DeviceStats, earliest: Date) -> some View {
        HStack(spacing: 8) {
            ForEach(ReportPeriod.allCases) { option in
                Button {
                    if option == .custom && period != .custom {
                        let current = bounds(device: device)
                        from = max(engine.calendar.startOfDay(for: earliest), current.lowerBound)
                        through = engine.calendar.startOfDay(for: current.upperBound.addingTimeInterval(-0.001))
                    }
                    period = option
                } label: {
                    periodLabel(option)
                }
                .buttonStyle(ListeningPressStyle())
                .accessibilityAddTraits(period == option ? .isSelected : [])
            }
        }
        .animation(reduceMotion ? nil : .spring(response: 0.34, dampingFraction: 0.82), value: period)
    }

    @ViewBuilder
    private func periodLabel(_ option: ReportPeriod) -> some View {
        let selected = period == option
        let label = Text(option.title)
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(selected ? ListeningTheme.mint : ListeningTheme.secondary)
            .padding(.horizontal, 12)
            .frame(minHeight: 44)
            .contentShape(Capsule())
        if selected, #available(iOS 26, *), !reduceTransparency {
            label.glassEffect(.regular.tint(ListeningTheme.mint.opacity(0.17)), in: .capsule)
                .glassEffectID("report-period-selection", in: periodSelection)
        } else if selected {
            label.background(ListeningTheme.mint.opacity(0.15), in: Capsule())
        } else {
            label
        }
    }

    @ViewBuilder
    private func reportContent(_ report: ReportSnapshot, isUpdating: Bool) -> some View {
        let current = report.current
        let range = report.request.range
        let days = dayCount(range)
        reportSummary(report, isUpdating: isUpdating)
        ReportDestinations(combined: combined, devices: devices, revision: revision)
        if current.totalSeconds > 0 {
            if !report.milestones.achievements.isEmpty {
                ListeningMilestonesView(milestones: report.milestones)
            }
            ReportTrend(library: current.library, range: range, engine: engine, dayCount: days,
                        viewportHeight: viewportHeight)
            ListeningMetrics(values: [
                (L10n.text("佩戴次数"), "\(current.sessionCount)"),
                (L10n.text("平均每次"), Fmt.hm(current.avgSessionSeconds)),
                (L10n.text("最长一次"), Fmt.hm(current.longestSession)),
                (L10n.text("日均时长"), Fmt.hm(current.totalSeconds / Double(days))),
                (L10n.text("活跃天数"), "\(current.activeDayCount) / \(days)"),
                (L10n.text("活跃日均"), Fmt.hm(current.activeDayAverage))
            ])
            .listeningPanel()
            ReportCalendar(stats: current, range: range, engine: engine, dayCount: days) { date in
                let end = engine.calendar.date(byAdding: .day, value: 1, to: date)!
                day = Day(date: date, stats: engine.report(for: current, in: date..<end))
            }
            rhythm(current.library)
            ListeningRhythmHeatmap(library: current.library).listeningPanel()
            volume(current)
            timeMachineAndWhoPanel(current)
            SourceBreakdown(values: current.library.sourceTotals)
            records(current)
            if report.share > 0 {
                ListeningRecord(title: L10n.text("本期设备占比"), value: report.share.formatted(.percent.precision(.fractionLength(0))),
                                detail: L10n.text("占各耳机时长之和")).listeningPanel()
            }
        } else {
            ListeningEmptyState(title: L10n.text("此周期暂无记录"), symbol: "calendar.badge.exclamationmark",
                                tint: ListeningTheme.mint)
        }
        if report.request.period != .all {
            Button { period = .all } label: {
                DurationPanel(title: L10n.text("历史总时长"), seconds: report.lifetime.totalSeconds, symbol: "clock.arrow.circlepath")
            }
            .buttonStyle(.plain)
        }
        PersonaPanel(stats: report.lifetime)
    }

    private func reportSummary(_ report: ReportSnapshot, isUpdating: Bool) -> some View {
        let current = report.current
        let lastDay = report.request.range.upperBound.addingTimeInterval(-0.001)
        let sortedIDs = [""] + devices.sorted { $0.totalSeconds > $1.totalSeconds }.map(\.id)
        let currentIndex = sortedIDs.firstIndex(of: selectedID) ?? 0
        let trendPoints: [GlowTrendChart.Point] = current.library.dailyTotals.keys.sorted().suffix(24).enumerated().map { idx, key in
            GlowTrendChart.Point(id: idx, label: String(key.suffix(5)), value: current.library.dailyTotals[key, default: 0])
        }
        return VStack(alignment: .leading, spacing: 14) {
            HStack {
                if let first = report.lifetime.first {
                    Text(L10n.format("首次记录 %@", Fmt.date(first)))
                }
                Spacer()
                if let last = report.lifetime.last {
                    Text(L10n.format("最近记录 %@", Fmt.date(last)))
                }
            }
            .font(.caption2.monospacedDigit())
            .foregroundStyle(ListeningTheme.secondary)

            // 设备视觉展示 + 左右切换设备圆钮（参考图 6）
            HStack {
                if sortedIDs.count > 1 {
                    Button {
                        let prev = (currentIndex - 1 + sortedIDs.count) % sortedIDs.count
                        selectedID = sortedIDs[prev]
                    } label: {
                        Image(systemName: "chevron.left")
                    }
                    .buttonStyle(ListeningCircleButtonStyle(size: 32))
                    .accessibilityLabel(L10n.text("上一副耳机"))
                }
                Spacer()
                HeadphoneIcon(
                    device: current,
                    model: preferences.model(for: current),
                    size: 56,
                    appearance: preferences.appearance(current),
                    fallbackToAudioMark: selectedID.isEmpty || preferences.model(for: current) == nil
                )
                Spacer()
                if sortedIDs.count > 1 {
                    Button {
                        let next = (currentIndex + 1) % sortedIDs.count
                        selectedID = sortedIDs[next]
                    } label: {
                        Image(systemName: "chevron.right")
                    }
                    .buttonStyle(ListeningCircleButtonStyle(size: 32))
                    .accessibilityLabel(L10n.text("下一副耳机"))
                }
            }

            VStack(alignment: .leading, spacing: 6) {
                Text(preferences.name(for: current))
                    .font(.headline)
                    .foregroundStyle(ListeningTheme.accent)
                MatrixDurationDisplay(
                    seconds: current.totalSeconds,
                    tint: ListeningTheme.text,
                    accent: ListeningTheme.mint,
                    dotSize: 4.5,
                    usesMatrix: preferences.usesMatrixClock
                )
                HStack(spacing: 8) {
                    Text("\(Fmt.date(report.request.range.lowerBound)) – \(Fmt.date(lastDay))")
                    if report.share > 0 && !selectedID.isEmpty {
                        Text("·")
                        Text(L10n.format("占全部 %@", report.share.formatted(.percent.precision(.fractionLength(0)))))
                            .foregroundStyle(ListeningTheme.mint)
                    }
                }
                .font(.caption)
                .foregroundStyle(ListeningTheme.secondary)
            }

            if trendPoints.count >= 2 {
                GlowTrendChart(points: trendPoints, tint: ListeningTheme.mint, highlight: ListeningTheme.blue, height: 92)
            } else if current.totalSeconds > 0 {
                ListeningActivityStrip(hourly: current.library.hourlyTotals, tint: ListeningTheme.blue,
                                       highlight: ListeningTheme.mint)
            }

            HStack(spacing: 10) {
                if current.totalSeconds > 0 {
                    ListeningAnalysisButton(report: current, history: report.lifetime,
                                            range: report.request.range, previousSeconds: report.previous)
                        .listeningActionStyle(prominent: false)
                        .id(report.request)
                }
                Spacer()
                if isUpdating {
                    ProgressView().tint(ListeningTheme.accent)
                } else if current.totalSeconds > 0 {
                    Button { showShare = true } label: {
                        Label(L10n.text("分享海报"), systemImage: "square.and.arrow.up")
                    }
                    .listeningActionStyle(prominent: true)
                }
            }

            if !isUpdating, let previous = report.previous, previous > 0 {
                let difference = (current.totalSeconds - previous) / previous
                let comparison = (difference >= 0 ? "+" : "") + difference.formatted(.percent.precision(.fractionLength(0)))
                Label(L10n.text("与上一周期相比") + " " + comparison,
                      systemImage: difference >= 0 ? "arrow.up.right" : "arrow.down.right")
                    .font(.footnote.weight(.medium).monospacedDigit())
                    .foregroundStyle(ListeningTheme.secondary)
            }
        }
        .listeningSummaryPanel(ListeningTheme.mint, highlight: ListeningTheme.blue)
        .contentTransition(.opacity)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.22), value: report.request)
    }

    private func rhythm(_ library: LibraryStats) -> some View {
        let busiest = ListeningPersona.busiestPart(library.hourlyTotals)
        let peakHour = library.hourlyTotals.max { $0.value < $1.value }?.key
        return VStack(alignment: .leading, spacing: 14) {
            Label(L10n.text("24 小时点阵时钟与节奏"), systemImage: "waveform")
                .listeningSectionHeading()
                .foregroundStyle(ListeningTheme.blue)

            HStack(spacing: 14) {
                StarHaloRing(
                    tint: ListeningTheme.blue,
                    highlight: ListeningTheme.mint,
                    hourly: library.hourlyTotals,
                    animated: false,
                    size: 158
                )
                VStack(alignment: .leading, spacing: 8) {
                    if let peakHour {
                        Text(L10n.text("这个时段使用最多"))
                            .font(.caption)
                            .foregroundStyle(ListeningTheme.secondary)
                        Text(String(format: "%02d:00–%02d:00", peakHour, (peakHour + 1) % 24))
                            .font(.headline.monospacedDigit())
                            .foregroundStyle(ListeningTheme.accent)
                    }
                    if let busiest {
                        HStack {
                            Text(L10n.text(busiest.label))
                            Spacer()
                            Text(busiest.share, format: .percent.precision(.fractionLength(0)))
                                .font(.caption.weight(.bold).monospacedDigit())
                                .foregroundStyle(ListeningTheme.mint)
                        }
                        .font(.subheadline.weight(.medium))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(ListeningTheme.mint.opacity(0.14), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }

            HourlyBars(hourly: library.hourlyTotals, height: 48)
            let parts = ListeningPersona.parts(library.hourlyTotals)
            if !parts.isEmpty {
                ListeningMetrics(values: parts.map { part in
                    (L10n.text(part.label), part.share.formatted(.percent.precision(.fractionLength(0))))
                })
            }
            Divider()
            Text(L10n.text("按星期汇总")).font(.subheadline.weight(.semibold))
            let weekday = localizedCalendar.shortStandaloneWeekdaySymbols
            let days = [2, 3, 4, 5, 6, 7, 1].map { (weekday[$0 - 1], library.weekdayTotals[$0, default: 0]) }
            ListeningBars(data: days, height: 48)
        }
        .listeningPanel()
    }

    private func timeMachineAndWhoPanel(_ current: DeviceStats) -> some View {
        let totalHours = current.totalSeconds / 3600.0
        let albums = max(1, Int((current.totalSeconds / 60.0 / 45.0).rounded()))
        let flights = totalHours / 14.0
        let avgDb = current.avgDb > 0 ? current.avgDb : 65.0
        // WHO 参考标准：80 dB 每周推荐上限 40 小时，每升高 3 dB 上限减半
        let weeklyBudgetHours = 40.0 * pow(2.0, (80.0 - avgDb) / 3.0)
        let spanRange: Range<Date> = {
            let start = min(current.first ?? anchor, anchor)
            let end = max(anchor, start.addingTimeInterval(86400))
            return start..<end
        }()
        let weeklyActualHours = totalHours / max(1.0, Double(dayCount(spanRange)) / 7.0)
        let whoUsage = min(1.0, weeklyActualHours / max(0.5, weeklyBudgetHours))

        return VStack(alignment: .leading, spacing: 14) {
            Label(L10n.text("聆听时光机 & WHO 护耳参考"), systemImage: "sparkles")
                .listeningSectionHeading()
                .foregroundStyle(ListeningTheme.accent)

            ListeningMetrics(values: [
                (L10n.text("黑胶专辑折算"), L10n.format("%lld 张", Int64(albums))),
                (L10n.text("跨洋航程折算"), String(format: "%.1f 趟", flights)),
                (L10n.text("WHO 推荐周上限"), weeklyBudgetHours >= 168 ? L10n.text("低风险") : String(format: "%.1f h/周", weeklyBudgetHours)),
            ])

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(L10n.text("基于 WHO 模型的平均暴露负荷"))
                        .font(.caption)
                        .foregroundStyle(ListeningTheme.secondary)
                    Spacer()
                    Text(whoUsage, format: .percent.precision(.fractionLength(0)))
                        .font(.caption.weight(.bold).monospacedDigit())
                        .foregroundStyle(whoUsage >= 0.85 ? ListeningTheme.rose : ListeningTheme.mint)
                }
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(ListeningTheme.border.opacity(0.25))
                        Capsule()
                            .fill(whoUsage >= 0.85 ? ListeningTheme.rose : ListeningTheme.mint)
                            .frame(width: max(8, geo.size.width * CGFloat(whoUsage)))
                    }
                }
                .frame(height: 6)
            }
        }
        .listeningPanel()
    }

    private func volume(_ current: DeviceStats) -> some View {
        VStack(alignment: .leading, spacing: 11) {
            Label(L10n.text("音量分布"), systemImage: "speaker.wave.2")
                .listeningSectionHeading()
                .foregroundStyle(ListeningTheme.amber)
            VolumeBadge(avgDb: current.avgDb)
            VolumeScale(db: current.avgDb)
            Text(String(format: "%.0f%% ≥ 80 dB", current.ge80Percent))
                .font(.caption).foregroundStyle(ListeningTheme.secondary)
            Divider()
            Grid(alignment: .leading, horizontalSpacing: 10, verticalSpacing: 11) {
                ForEach(Array(current.library.volumeBuckets.enumerated()), id: \.offset) { index, bucket in
                    let share = current.measuredSeconds > 0 ? bucket.seconds / current.measuredSeconds : 0
                    let progress = ProgressView(value: share)
                        .tint(index >= 3 ? ListeningTheme.rose : ListeningTheme.mint)
                        .accessibilityHidden(true)
                    GridRow {
                        Text(bucket.label)
                        if !typeSize.isAccessibilitySize { progress }
                        Text(share, format: .percent.precision(.fractionLength(0)))
                            .gridCellAnchor(.trailing)
                    }
                    .accessibilityElement(children: .combine)
                    if typeSize.isAccessibilitySize { progress }
                }
            }
            .font(.caption.monospacedDigit())
        }
        .listeningPanel()
    }

    private func records(_ current: DeviceStats) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(L10n.text("本期纪录"), systemImage: "trophy")
                .listeningSectionHeading()
                .foregroundStyle(ListeningTheme.rose)
            if let day = current.library.longestDay {
                ListeningRecord(title: L10n.text("单日最长"), value: Fmt.hm(day.seconds), detail: Fmt.prettyDay(day.day))
            }
            if let streak = current.library.longestStreak {
                ListeningRecord(title: L10n.text("最长连续使用"), value: "\(streak.days) " + L10n.text("天"),
                                detail: "\(Fmt.prettyDay(streak.from)) – \(Fmt.prettyDay(streak.to))")
            }
            if let month = current.library.bestMonth {
                ListeningRecord(title: L10n.text("单月最高"), value: Fmt.hm(month.seconds), detail: Fmt.prettyMonth(month.month))
            }
        }
        .listeningPanel()
    }
}

private struct TrendBucket: Identifiable {
    let date: Date
    var seconds: Double
    var id: Date { date }
}

private struct ReportTrend: View {
    let library: LibraryStats
    let range: Range<Date>
    let engine: StatsEngine
    let dayCount: Int
    let viewportHeight: CGFloat
    @State private var selected: TrendBucket?
    @State private var chartVisible = false
    @State private var sweepStart: Date?
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage("preferences.minimalEffects") private var minimalEffects = false
    private let sweepDuration = 1.2

    var body: some View {
        let component: Calendar.Component = dayCount <= 120 ? .day : dayCount <= 840 ? .weekOfYear : .month
        let data = buckets(component)
        let canSweep = !minimalEffects && chartVisible && scenePhase == .active && !reduceMotion && selected == nil
            && (2...120).contains(data.count)
        let sweepRange = canSweep ? range : nil
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 10) {
                VStack(alignment: .leading, spacing: 4) {
                    Label(L10n.text("聆听趋势"), systemImage: "chart.xyaxis.line")
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(ListeningTheme.mint)
                        .accessibilityAddTraits(.isHeader)
                    Text(L10n.text(component == .day ? "按日" : component == .weekOfYear ? "按周" : "按月") + " · "
                         + L10n.text("峰值") + " " + Fmt.hm(data.map(\.seconds).max() ?? 0))
                        .font(.caption)
                        .foregroundStyle(ListeningTheme.secondary)
                }
                Spacer(minLength: 6)
                if let selected {
                    Text("\(Fmt.date(selected.date)) · \(Fmt.hm(selected.seconds))")
                        .font(.caption.weight(.semibold).monospacedDigit())
                        .foregroundStyle(ListeningTheme.accent)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .listeningGlassControl(tint: ListeningTheme.accent, selected: true)
                        .transition(.opacity.combined(with: .scale(scale: 0.92)))
                }
            }
            TimelineView(.animation(minimumInterval: 0.075, paused: !canSweep || sweepStart == nil)) { context in
                let elapsed = sweepStart.map { context.date.timeIntervalSince($0) }
                let progress = canSweep ? elapsed.map { min(1, max(0, $0 / sweepDuration)) } : nil
                chart(data, sweep: progress)
            }
            .background {
                GeometryReader { geometry in
                    let bounds = geometry.frame(in: .named(reportViewport))
                    let overlap = min(viewportHeight, bounds.maxY) - max(0, bounds.minY)
                    let visible = bounds.height > 0 && overlap >= bounds.height * 0.25
                    Color.clear
                        .onAppear { chartVisible = visible }
                        .onChange(of: visible) { chartVisible = $0 }
                        .onDisappear { chartVisible = false }
                }
            }
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.22), value: range)
        }
        .animation(reduceMotion ? nil : .spring(response: 0.28, dampingFraction: 0.8), value: selected?.date)
        .onChange(of: range) { _ in selected = nil }
        .onChange(of: library.dailyTotals) { _ in selected = nil }
        .listeningPanel()
        .task(id: sweepRange) { await sweepLine(ifVisible: sweepRange != nil) }
    }

    private func chart(_ data: [TrendBucket], sweep: Double?) -> some View {
        let accent = ListeningTheme.mint
        let shine = colorScheme == .dark ? Color.white : ListeningTheme.text
        let center = CGFloat(sweep ?? 0) * 1.26 - 0.13
        // 光束的端点位于绘图区之外时整条线恢复原色，无需持续重绘。
        let line = LinearGradient(
            colors: [accent, sweep == nil ? accent : shine, accent],
            startPoint: UnitPoint(x: center - 0.12, y: 0.5),
            endPoint: UnitPoint(x: center + 0.12, y: 0.5)
        )
        return Chart {
            ForEach(data) { point in
                AreaMark(x: .value("Date", point.date), y: .value("Hours", point.seconds / 3600))
                    .interpolationMethod(.monotone)
                    .foregroundStyle(LinearGradient(colors: [accent.opacity(0.31), ListeningTheme.blue.opacity(0.04)],
                                                    startPoint: .top, endPoint: .bottom))
                LineMark(x: .value("Date", point.date), y: .value("Hours", point.seconds / 3600))
                    .interpolationMethod(.monotone)
                    .lineStyle(StrokeStyle(lineWidth: 2.6, lineCap: .round, lineJoin: .round))
                    .foregroundStyle(line)
                    .alignsMarkStylesWithPlotArea()
            }
            if let selected {
                RuleMark(x: .value("Date", selected.date))
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [3, 3]))
                    .foregroundStyle(ListeningTheme.secondary.opacity(0.60))
                PointMark(x: .value("Date", selected.date), y: .value("Hours", selected.seconds / 3600))
                    .symbol {
                        ZStack {
                            Circle().fill(accent.opacity(0.22)).frame(width: 20, height: 20)
                            Circle().fill(accent).frame(width: 8, height: 8)
                        }
                    }
            }
        }
        .frame(height: 164)
        .chartYAxisLabel("h")
        .chartYAxis {
            AxisMarks(position: .leading, values: .automatic(desiredCount: 4)) { _ in
                AxisGridLine().foregroundStyle(ListeningTheme.border.opacity(0.70))
                AxisValueLabel().foregroundStyle(ListeningTheme.secondary)
            }
        }
        .chartOverlay { proxy in
            GeometryReader { geometry in
                Rectangle().fill(.clear).contentShape(Rectangle())
                    .gesture(SpatialTapGesture().onEnded { value in
                        highlight(data, x: value.location.x - geometry[proxy.plotAreaFrame].minX, proxy: proxy)
                    })
                    .simultaneousGesture(DragGesture().onChanged { value in
                        if abs(value.translation.width) > abs(value.translation.height) {
                            highlight(data, x: value.location.x - geometry[proxy.plotAreaFrame].minX, proxy: proxy)
                        }
                    })
            }
        }
    }

    @MainActor
    private func sweepLine(ifVisible visible: Bool) async {
        guard !Task.isCancelled else { return }
        sweepStart = nil
        guard visible else { return }
        do {
            try await Task.sleep(for: .milliseconds(140))
            guard !Task.isCancelled else { return }
            sweepStart = .now
            try await Task.sleep(for: .seconds(sweepDuration))
            guard !Task.isCancelled else { return }
            sweepStart = nil
        } catch {
            // 失去可见性时由新任务清除起点，取消的任务不覆盖新一轮动画。
        }
    }

    private func highlight(_ data: [TrendBucket], x: CGFloat, proxy: ChartProxy) {
        guard let date: Date = proxy.value(atX: x),
              let nearest = data.min(by: { abs($0.date.timeIntervalSince(date)) < abs($1.date.timeIntervalSince(date)) }),
              selected?.date != nearest.date else { return }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        withAnimation(reduceMotion ? nil : .spring(response: 0.24, dampingFraction: 0.8)) { selected = nearest }
    }

    private func buckets(_ component: Calendar.Component) -> [TrendBucket] {
        var calendar = engine.calendar
        calendar.firstWeekday = 2
        var buckets: [TrendBucket] = []
        var date = range.lowerBound
        while date < range.upperBound {
            let group = calendar.dateInterval(of: component, for: date)!.start
            let amount = library.dailyTotals[engine.dayKey(date), default: 0]
            if buckets.last?.date == group {
                buckets[buckets.count - 1].seconds += amount
            } else {
                buckets.append(TrendBucket(date: group, seconds: amount))
            }
            date = calendar.date(byAdding: .day, value: 1, to: date)!
        }
        return buckets
    }
}

private struct ReportCalendar: View {
    let stats: DeviceStats
    let range: Range<Date>
    let engine: StatsEngine
    let dayCount: Int
    let select: (Date) -> Void
    @State private var monthSelection: TrendBucket?
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.listeningContentWidth) private var pageWidth
    @ScaledMetric(relativeTo: .caption2) private var compactDaySize: CGFloat = 21

    private var monthMode: Bool { dayCount > 371 }
    private var compact: Bool { !monthMode && dayCount > 60 }
    private var offset: Int { (engine.calendar.component(.weekday, from: range.lowerBound) + 5) % 7 }
    private var heatColors: [Color] {
        [ListeningTheme.background, ListeningTheme.accentFill, ListeningTheme.accent.opacity(0.27),
         ListeningTheme.calendarHigh, ListeningTheme.accent]
    }

    var body: some View {
        let cells = values()
        let nonzero = cells.map(\.seconds).filter { $0 > 0 }.sorted()
        // 扣除面板两侧内边距与列间距，优先将一年排成完整的行。
        let monthsPerRow = [12, 6, 4].first { count in
            CGFloat(count) * compactDaySize + CGFloat(count - 1) * 4 <= pageWidth - 32
        } ?? 3
        let columns = Array(repeating: GridItem(.flexible(), spacing: 4), count: monthMode ? monthsPerRow : 7)
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text(L10n.text("聆听日历")).font(.title3.weight(.semibold))
                Spacer(minLength: 6)
                Text(L10n.text(monthMode ? "按月" : "按日"))
                    .font(.caption).foregroundStyle(ListeningTheme.secondary)
            }
            if monthMode {
                let yearly = Dictionary(grouping: cells) { engine.calendar.component(.year, from: $0.date) }
                ForEach(yearly.keys.sorted(), id: \.self) { year in
                    Text(year.formatted(.number.grouping(.never))).font(.caption.weight(.semibold))
                    LazyVGrid(columns: columns, spacing: 4) {
                        ForEach(yearly[year, default: []]) { cell in cellView(cell, values: nonzero) }
                    }
                }
            } else if compact {
                ScrollView(.horizontal) {
                    let rows = Array(repeating: GridItem(.fixed(compactDaySize), spacing: 3), count: 7)
                    LazyHGrid(rows: rows, spacing: 3) {
                        ForEach(0..<offset, id: \.self) { _ in Color.clear.frame(width: compactDaySize) }
                        ForEach(cells) { cell in cellView(cell, values: nonzero).frame(width: compactDaySize) }
                    }
                    .padding(.bottom, 8)
                }
            } else {
                LazyVGrid(columns: columns, spacing: 5) {
                    let names = weekdayNames
                    ForEach([1, 2, 3, 4, 5, 6, 0], id: \.self) { index in
                        Text(names[index]).font(.caption2).foregroundStyle(ListeningTheme.secondary)
                    }
                    ForEach(0..<offset, id: \.self) { _ in Color.clear.frame(height: 34) }
                    ForEach(cells) { cell in cellView(cell, values: nonzero) }
                }
            }
            HStack(spacing: 5) {
                Text(L10n.text("较少"))
                ForEach(0..<heatColors.count, id: \.self) { level in
                    RoundedRectangle(cornerRadius: 3)
                        .fill(heatColors[level])
                        .frame(width: 12, height: 12)
                        .accessibilityHidden(true)
                }
                Text(L10n.text("较多"))
            }
            .font(.caption2)
            .foregroundStyle(ListeningTheme.secondary)
            .accessibilityElement(children: .combine)
            if let monthSelection {
                let month = String(engine.dayKey(monthSelection.date).prefix(7))
                Text("\(Fmt.prettyMonth(month)) · \(Fmt.hm(monthSelection.seconds))").font(.footnote)
            }
        }
        .onChange(of: range) { _ in monthSelection = nil }
        .listeningPanel()
    }

    private var weekdayNames: [String] {
        var calendar = engine.calendar
        calendar.locale = L10n.locale
        return calendar.veryShortStandaloneWeekdaySymbols
    }

    private func values() -> [TrendBucket] {
        if monthMode {
            let months = Dictionary(uniqueKeysWithValues: stats.monthly)
            let calendar = engine.calendar
            var date = calendar.dateInterval(of: .year, for: range.lowerBound)!.start
            var cells: [TrendBucket] = []
            while date < range.upperBound {
                cells.append(TrendBucket(date: date, seconds: months[String(engine.dayKey(date).prefix(7)), default: 0]))
                date = calendar.date(byAdding: .month, value: 1, to: date)!
            }
            return cells
        }
        return (0..<dayCount).compactMap { offset in
            guard let date = engine.calendar.date(byAdding: .day, value: offset, to: range.lowerBound) else { return nil }
            return TrendBucket(date: date, seconds: stats.library.dailyTotals[engine.dayKey(date), default: 0])
        }
    }

    private func cellView(_ cell: TrendBucket, values: [Double]) -> some View {
        let level = cell.seconds == 0 ? 0 : 1 + [0.25, 0.5, 0.75].filter {
            let index = max(0, Int((Double(values.count) * $0).rounded(.up)) - 1)
            return !values.isEmpty && cell.seconds > values[index]
        }.count
        let number = engine.calendar.component(monthMode ? .month : .day, from: cell.date)
        return Button {
            if monthMode {
                monthSelection = cell
            } else {
                select(cell.date)
            }
        } label: {
            Text("\(number)").font(.caption2.monospacedDigit().weight(.semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .foregroundStyle(level >= 3 ? (colorScheme == .dark ? Color.black : Color.white) : ListeningTheme.text)
                .frame(maxWidth: .infinity, minHeight: monthMode ? 29 : compact ? compactDaySize : 39)
                .background(heatColors[level], in: RoundedRectangle(cornerRadius: 6))
                .overlay {
                    if monthSelection?.id == cell.id {
                        RoundedRectangle(cornerRadius: 6)
                            .strokeBorder(level >= 3 ? ListeningTheme.text : ListeningTheme.accent, lineWidth: 2)
                            .allowsHitTesting(false)
                    }
                }
        }
        .buttonStyle(.plain)
        .disabled(!monthMode && cell.seconds == 0)
        .accessibilityLabel(Fmt.date(cell.date))
        .accessibilityValue(Fmt.hm(cell.seconds))
        .accessibilityAddTraits(monthSelection?.id == cell.id ? .isSelected : [])
    }
}

struct DayDetailView: View {
    let stats: DeviceStats
    let date: Date
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ListeningPage {
                DurationPanel(title: L10n.text("聆听时长"), seconds: stats.totalSeconds, symbol: "waveform")
                if stats.totalSeconds > 0 { VolumeBadge(avgDb: stats.avgDb).listeningPanel() }
                DailyTimeline(stats: stats)
                SourceBreakdown(values: stats.library.sourceTotals)
            }
            .navigationTitle(Fmt.date(date))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button { dismiss() } label: { Image(systemName: "xmark") }
                        .buttonStyle(ListeningCircleButtonStyle(size: 32))
                        .accessibilityLabel(L10n.text("关闭"))
                }
            }
        }
    }
}
