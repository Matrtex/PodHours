// 「统计」标签页：周期筛选、核心指标、健康关联、AI 解读与趣味玩法入口。

import SwiftUI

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
    var leaderboardCombined: DeviceStats? = nil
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
    @State private var shareSnapshot: ReportSnapshot?
    @AppStorage("preferences.statsOrder") private var statsOrder = ""
    @AppStorage("preferences.statsHidden") private var statsHidden = ""
    @Namespace private var periodSelection
    @EnvironmentObject private var preferences: Preferences
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    private let engine = StatsEngine()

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

    private struct ReportSnapshot: Identifiable {
        var id: Request { request }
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
        let activeReport = report.flatMap { $0.request == request ? $0 : nil }
        return NavigationStack {
            ListeningPage(onRefresh: onRefresh, wallpaper: .report) {
                ListeningHeading(title: L10n.text("聆听报告")) {
                    HStack(spacing: 8) {
                        if report != nil {
                            Button {
                                guard let current = activeReport else { return }
                                shareSnapshot = current
                            } label: {
                                Image(systemName: "square.and.arrow.up")
                            }
                            .buttonStyle(ListeningCircleButtonStyle(size: 36, prominent: true))
                            .disabled(activeReport == nil)
                            .opacity(activeReport == nil ? 0.45 : 1)
                            .accessibilityLabel(L10n.text("分享报告"))
                        }
                        Button(action: openDataSource) {
                            Image(systemName: "arrow.down.circle")
                        }
                        .buttonStyle(ListeningCircleButtonStyle(size: 36))
                        .accessibilityLabel(L10n.text("数据来源"))

                        NavigationLink {
                            StatsLayoutView()
                        } label: {
                            Image(systemName: "slider.horizontal.3")
                        }
                        .buttonStyle(ListeningCircleButtonStyle(size: 36))
                        .accessibilityLabel(L10n.text("整理统计卡片"))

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
                    ReportDestinations(combined: nil, leaderboardCombined: nil, devices: [], revision: revision)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .listeningBarBackground(for: .tabBar)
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
            .sheet(item: $shareSnapshot) { snapshot in
                ShareReportView(report: snapshot.current, title: preferences.name(for: snapshot.current),
                                lifetime: snapshot.lifetime)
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
            LeaderboardView(combined: leaderboardCombined)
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
        let hiddenSet = Set(statsHidden.split(separator: ",").map(String.init))
        let visibleSections = StatsSection.ordered(statsOrder).filter { !hiddenSet.contains($0.rawValue) }
        reportSummary(report, isUpdating: isUpdating)
        ReportDestinations(combined: combined, leaderboardCombined: leaderboardCombined, devices: devices, revision: revision)
        if current.totalSeconds > 0 {
            ForEach(visibleSections) { section in
                statsSectionView(section, report: report, range: range, days: days)
            }
            if report.share > 0 {
                ListeningRecord(title: L10n.text("本期设备占比"), value: report.share.formatted(.percent.precision(.fractionLength(0))),
                                detail: L10n.text("占各耳机时长之和")).listeningPanel()
            }
        } else {
            ListeningEmptyState(title: L10n.text("此周期暂无记录"), symbol: "calendar.badge.exclamationmark",
                                tint: ListeningTheme.mint)
            if visibleSections.contains(.heatmap) {
                AnnualHeatmapCard(lifetime: report.lifetime, anchor: anchor, engine: engine) { date in
                    openDayDetail(date, from: report.lifetime)
                }
            }
        }
        if report.request.period != .all {
            Button { period = .all } label: {
                DurationPanel(title: L10n.text("历史总时长"), seconds: report.lifetime.totalSeconds, symbol: "clock.arrow.circlepath")
            }
            .buttonStyle(.plain)
        }
    }

    @ViewBuilder
    private func statsSectionView(_ section: StatsSection, report: ReportSnapshot, range: Range<Date>, days: Int) -> some View {
        let current = report.current
        let isSingleDevice = !report.request.device.isEmpty
        let scopedTotals: [Double] = isSingleDevice
            ? [current.totalSeconds]
            : devices.map { report.request.period == .all ? $0.totalSeconds : engine.seconds(for: $0, in: range) }
        let overMinuteCount = scopedTotals.filter { $0 > 60 }.count
        let activeCount = overMinuteCount > 0 ? overMinuteCount : scopedTotals.filter { $0 > 0 }.count
        let topShare: Double? = isSingleDevice
            ? (current.totalSeconds > 0 ? 1.0 : nil)
            : scopedTotals.max().flatMap { ($0 > 0 && current.totalSeconds > 0) ? min(1.0, $0 / current.totalSeconds) : nil }
        let resolvedPeriodDays: Int? = report.request.period == .all ? nil : days
        switch section {
        case .featured:
            FeaturedHeadphoneCard(devices: devices, anchor: anchor, engine: engine) { selected in
                selectedID = selected.id
            }
        case .milestones:
            if !report.milestones.achievements.isEmpty { ListeningMilestonesView(milestones: report.milestones) }
        case .trend:
            ReportTrend(library: current.library, range: range, engine: engine, dayCount: days)
        case .metrics:
            ListeningMetrics(values: [
                (L10n.text("佩戴次数"), "\(current.sessionCount)"),
                (L10n.text("平均每次"), Fmt.hm(current.avgSessionSeconds)),
                (L10n.text("最长一次"), Fmt.hm(current.longestSession)),
                (L10n.text("日均时长"), Fmt.hm(current.totalSeconds / Double(days))),
                (L10n.text("活跃天数"), "\(current.activeDayCount) / \(days)"),
                (L10n.text("活跃日均"), Fmt.hm(current.activeDayAverage))
            ])
            .listeningPanel()
        case .heatmap:
            AnnualHeatmapCard(lifetime: report.lifetime, anchor: anchor, engine: engine) { date in
                openDayDetail(date, from: report.lifetime)
            }
        case .hearingHealth:
            HearingHealthPanel(lifetime: report.lifetime, anchor: anchor, engine: engine)
        case .noiseReduction:
            if preferences.showNoiseReductionCard { NoiseReductionAssessmentCard(current: current) }
        case .calendar:
            ReportCalendar(stats: current, range: range, engine: engine, dayCount: days) { date in
                openDayDetail(date, from: current)
            }
        case .rhythm:
            StatsRhythmPanel(library: current.library, engine: engine)
        case .heatmapMatrix:
            ListeningRhythmHeatmap(library: current.library).listeningPanel()
        case .volume:
            StatsVolumePanel(current: current)
        case .timeMachine:
            ListeningTimeMachineCard(
                stats: current,
                anchor: anchor,
                deviceCount: activeCount,
                topDeviceShare: topShare,
                periodDays: resolvedPeriodDays
            ).listeningPanel()
        case .achievements:
            ListeningAchievementWallView(
                stats: current,
                deviceCount: activeCount,
                topDeviceShare: topShare,
                periodDays: resolvedPeriodDays
            ).listeningPanel()
        case .sources:
            SourceBreakdown(values: current.library.sourceTotals)
        case .records:
            StatsRecordsPanel(current: current)
        case .persona:
            PersonaPanel(stats: report.lifetime)
        }
    }

    private func openDayDetail(_ date: Date, from source: DeviceStats) {
        guard let end = engine.calendar.date(byAdding: .day, value: 1, to: date) else { return }
        day = Day(date: date, stats: engine.report(for: source, in: date..<end))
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
                    Button { shareSnapshot = report } label: {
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
        .listeningSummaryPanel(ListeningTheme.mint, highlight: ListeningTheme.blue, snowVariant: .splitPatches)
        .contentTransition(.opacity)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.22), value: report.request)
    }
}
