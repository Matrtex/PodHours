import SwiftUI

/// 每天只记录一次心情，数据保存在本机。
final class MoodStore: ObservableObject {
    static let moods: [(emoji: String, label: String)] = [
        ("😄", "开心"), ("😌", "平静"), ("🎧", "沉浸"), ("😫", "疲惫"), ("😴", "困倦"),
    ]
    @Published var entries: [String: Int] = [:]
    private let key = "mood.entries.v1"

    init() {
        if let data = UserDefaults.standard.data(forKey: key),
           let decoded = try? JSONDecoder().decode([String: Int].self, from: data) {
            entries = decoded
        }
    }

    func setMood(_ index: Int, forDay day: String) {
        if entries[day] == index {
            entries[day] = nil
        } else {
            entries[day] = index
        }
        if let data = try? JSONEncoder().encode(entries) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }
}

struct TodayView: View {
    let library: ListeningLibrary?
    let hasLoaded: Bool
    let errorText: String?
    let anchor: Date
    let source: ReportSource
    @Binding var selectedDay: Date?
    let onRefresh: () async -> Void
    let openDataSource: () -> Void
    @State private var historicalReport: (request: DayRequest, stats: DeviceStats)?
    @State private var memory: Memory?
    @State private var lastMemoryKey: String?
    @AppStorage("preferences.dailyOrder") private var order = ""
    @AppStorage("preferences.dailyHidden") private var hidden = ""
    @AppStorage(ThemeChoice.autoHolidayKey) private var autoHolidayTheme = true
    @Environment(\.dynamicTypeSize) private var typeSize
    @EnvironmentObject private var preferences: Preferences

    private var combined: DeviceStats? { library?.combined }
    private var coverageStart: Date? { library?.coverageStart }
    private var cal: Calendar { engine.calendar }
    private let engine = StatsEngine()

    private var dateRange: ClosedRange<Date> {
        let latest = cal.startOfDay(for: anchor)
        let earliest = cal.startOfDay(for: coverageStart ?? combined?.first ?? anchor)
        return min(earliest, latest)...latest
    }

    private var displayedDay: Date {
        guard let selectedDay, dateRange.contains(selectedDay) else { return dateRange.upperBound }
        return selectedDay
    }

    private var isAnchorDay: Bool { displayedDay == dateRange.upperBound }
    private var isToday: Bool { source == .health && isAnchorDay }
    private var anchorTitle: String { L10n.text(source == .health ? "今天" : "导出日概览") }

    private struct DayRequest: Equatable {
        let revision: UUID
        let interval: DateInterval
    }

    private struct Memory: Identifiable {
        let id: String
        let date: Date
        let stats: DeviceStats
    }

    var body: some View {
        let day = displayedDay
        let dayKey = engine.dayKey(day)
        let hiddenSections = Set(hidden.split(separator: ","))
        let sections = DailySection.ordered(order).filter { !hiddenSections.contains(Substring($0.rawValue)) }
        let request = historicalRequest(on: day, sections: sections)
        let daily = request == nil ? library?.anchorReport : historicalReport.flatMap { $0.request == request ? $0.stats : nil }
        NavigationStack {
            ListeningPage(onRefresh: onRefresh, wallpaper: .today,
                          loadingMessage: hasLoaded ? nil : L10n.text("正在读取健康数据…")) {
                ListeningHeading(title: isAnchorDay ? anchorTitle : L10n.text("当日概览")) {
                    let _ = autoHolidayTheme
                    let effectiveTheme = preferences.theme.resolvedEffective
                    HStack(spacing: 10) {
                        if effectiveTheme.isFestival && !preferences.minimalEffects {
                            FestivalOrnamentView(theme: effectiveTheme, height: 54)
                        }
                        if #available(iOS 16.2, *), isToday {
                            ListeningLiveActivityButton()
                        }
                    }
                }
                if let combined, let library {
                    annualBanner(combined: combined, library: library)
                }
                TodayDateControls(day: Binding(get: { displayedDay }, set: selectDay),
                                  range: dateRange, calendar: cal, anchorTitle: anchorTitle)
                AvailableReleaseBanner()
            if let errorText {
                ListeningEmptyState(title: L10n.text("健康数据读取失败"), symbol: "exclamationmark.triangle",
                                    detail: errorText)
            } else if let combined {
                if combined.library.dailyTotals[dayKey, default: 0] == 0 {
                    ListeningEmptyState(title: L10n.text("当日暂无耳机聆听记录"), symbol: "calendar")
                }
            } else {
                ListeningEmptyState(title: L10n.text("暂无耳机聆听记录"),
                                    detail: source == .health
                                        ? L10n.text("请在「设置 → 隐私与安全性 → 健康 → PodsStats」检查「耳机音频暴露」权限。")
                                        : nil,
                                    tint: ListeningTheme.rose)
            }
            if combined == nil || errorText != nil {
                Button(action: openDataSource) {
                    Label(L10n.text("数据来源"), systemImage: "square.and.arrow.down")
                }
                .listeningActionStyle(prominent: true)
            }
            ForEach(sections) { section in
                if section == .mood {
                    if source == .health { TodayMoodCard(day: day, isToday: isToday) }
                } else if section == .places {
                    if source == .health {
                        ListeningPlacesButton(today: day, seconds: combined.map { $0.library.dailyTotals[dayKey, default: 0] })
                    }
                } else if let combined {
                    content(combined, daily: daily, day: day, section: section)
                }
            }
            if source == .health, let lastUpdated = library?.observedAt {
                Label(L10n.format("更新于 %@", Fmt.updated(lastUpdated)), systemImage: "clock")
                    .font(.caption)
                    .foregroundStyle(ListeningTheme.secondary)
                    .padding(.horizontal, 6)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .listeningBarBackground(for: .tabBar)
        }
        .onAppear { AudioRouteBatteryMonitor.shared.queryStandardBLEBatteryIfAuthorized() }
        .task(id: request) {
            guard let request, let combined, historicalReport?.request != request else { return }
            let engine = self.engine
            let stats = await Task.detached(priority: .userInitiated) {
                engine.report(for: combined, in: request.interval.start..<request.interval.end)
            }.value
            guard !Task.isCancelled else { return }
            historicalReport = (request, stats)
        }
        .sheet(item: $memory) { memory in
            DayDetailView(stats: memory.stats, date: memory.date)
        }
        .onChange(of: dateRange) { range in
            // 读取范围缩短时清除失效日期，重新扩大范围也不会跳回旧选择。
            if let selectedDay, !range.contains(selectedDay) { self.selectedDay = nil }
        }
    }

    private func selectDay(_ value: Date) {
        let day = cal.startOfDay(for: value)
        guard dateRange.contains(day), day != displayedDay else { return }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        selectedDay = day == dateRange.upperBound ? nil : day
    }

    private func historicalRequest(on day: Date, sections: [DailySection]) -> DayRequest? {
        guard let library, sections.contains(.overview) || sections.contains(.timeline),
              !cal.isDate(day, inSameDayAs: library.observedAt),
              let interval = cal.dateInterval(of: .day, for: day) else { return nil }
        return DayRequest(revision: library.revision, interval: interval)
    }

    @ViewBuilder
    private func content(_ c: DeviceStats, daily: DeviceStats?, day: Date, section: DailySection) -> some View {
        switch section {
        case .overview:
            if let daily { overview(c, day: day, daily: daily) }
        case .timeline:
            if let daily {
                VStack(alignment: .leading, spacing: 10) {
                    Label(L10n.text("24 小时分布"), systemImage: "waveform.path")
                        .listeningSectionHeading()
                        .foregroundStyle(ListeningTheme.blue)
                    DailyTimeline(stats: daily, showsSessions: false)
                    let sessions = daily.library.dailySessions[engine.dayKey(day), default: []]
                    if !sessions.isEmpty {
                        DisclosureGroup(L10n.text("每次佩戴")) {
                            LazyVStack(alignment: .leading, spacing: 6) {
                                ForEach(sessions, id: \.start) { session in
                                    ListeningRecord(title: "\(Fmt.time(session.start)) – \(Fmt.time(session.end))",
                                                    value: Fmt.hm(session.duration), detail: session.deviceName)
                                }
                            }
                            .padding(.top, 8)
                        }
                        .listeningPanel()
                    }
                }
            }
        case .week:
            weekCard(c, ending: day)
        case .devices:
            usedDevices(on: engine.dayKey(day))
        case .places, .mood:
            EmptyView()
        }
    }

    @ViewBuilder
    private func annualBanner(combined: DeviceStats, library: ListeningLibrary) -> some View {
        let year = cal.component(.year, from: anchor)
        NavigationLink {
            AnnualReportView(combined: combined, devices: library.devices, revision: library.revision)
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "waveform.path.ecg")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(ListeningTheme.accent)
                    .frame(width: 34, height: 34)
                    .background(ListeningTheme.accentFill, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                Text(L10n.text("年度收听报告"))
                    .font(.subheadline.weight(.semibold))
                Spacer()
                Text(String(year))
                    .font(.subheadline.weight(.semibold).monospacedDigit())
                    .foregroundStyle(ListeningTheme.secondary)
                Image(systemName: "chevron.forward")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(ListeningTheme.secondary)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .listeningGlassControl(tint: ListeningTheme.accent, interactive: true)
        }
        .buttonStyle(ListeningPressStyle())
    }

    private func overview(_ c: DeviceStats, day: Date, daily: DeviceStats) -> some View {
        let dayKey = engine.dayKey(day)
        let previousDay = cal.date(byAdding: .day, value: -1, to: day)
        let previousSeconds: Double? = previousDay.flatMap { previous in
            if let coverageStart, previous < coverageStart { return nil }
            return c.library.dailyTotals[engine.dayKey(previous), default: 0]
        }
        let seconds = c.library.dailyTotals[dayKey, default: 0]
        let comparison = previousSeconds.flatMap { previous -> String? in
            let difference = seconds - previous
            guard difference != 0 else { return nil }
            let key = difference > 0 ? "比前一天多 %@" : "比前一天少 %@"
            return L10n.format(key, Fmt.hm(abs(difference)))
        }
        let volume = c.library.avgDb(onDay: dayKey).map {
            $0.formatted(.number.precision(.fractionLength(1)).locale(L10n.locale)) + " dB"
        } ?? "—"
        let topDeviceToday = (library?.devices ?? [])
            .map { ($0, $0.library.dailyTotals[dayKey] ?? 0) }
            .filter { $0.1 > 0 }
            .max { $0.1 < $1.1 }?.0
        let accent = ListeningTheme.accent
        let highlight = ListeningTheme.highlight
        let showWave = !preferences.minimalEffects && preferences.homeMotion == .musicWave && seconds > 0
        let hourlyPoints: [GlowTrendChart.Point] = (0..<24).map { h in
            GlowTrendChart.Point(id: h, label: h % 6 == 0 ? "\(h):00" : "", value: daily.library.hourlyTotals[h, default: 0])
        }

        return VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.text(isToday ? "今日耳机使用" : "当日耳机使用"))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(ListeningTheme.secondary)
                    Text(Fmt.date(day))
                        .font(.caption)
                        .foregroundStyle(ListeningTheme.secondary.opacity(0.85))
                }
                Spacer()
                Button {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    preferences.usesMatrixClock.toggle()
                } label: {
                    Image(systemName: preferences.usesMatrixClock ? "circle.grid.3x3.fill" : "textformat.123")
                }
                .buttonStyle(ListeningCircleButtonStyle(size: 34))
                .accessibilityLabel(L10n.text("切换点阵数字样式"))
            }

            // 居中高清设备实物图 + 对称动态频谱（可在设置关掉花里胡哨或切星环模式）
            if let topDeviceToday {
                HStack(spacing: 16) {
                    if showWave {
                        AudioSpectrumBars(tint: accent, highlight: highlight, active: isToday)
                    }
                    HeadphoneIcon(
                        device: topDeviceToday,
                        model: preferences.model(for: topDeviceToday),
                        size: 52,
                        appearance: preferences.appearance(topDeviceToday)
                    )
                    if showWave {
                        AudioSpectrumBars(tint: highlight, highlight: accent, active: isToday)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 4)

                Text(L10n.format("今日使用最多 · %@", preferences.name(for: topDeviceToday)))
                    .font(.caption.weight(.medium))
                    .foregroundStyle(ListeningTheme.secondary)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 5)
                    .listeningGlassControl(tint: accent, selected: false)
                    .frame(maxWidth: .infinity)
            }

            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 6) {
                    MatrixDurationDisplay(
                        seconds: seconds,
                        tint: ListeningTheme.text,
                        accent: accent,
                        dotSize: 4.8,
                        usesMatrix: preferences.usesMatrixClock
                    )
                    if let comparison {
                        Text(comparison)
                            .font(.caption.weight(.medium))
                            .foregroundStyle(accent)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if source == .health && preferences.dailyLimit > 0 {
                    TodayGoal(seconds: seconds, target: Double(preferences.dailyLimit) * 60, compact: true,
                              accent: accent, highlight: highlight)
                }
            }

            if isToday {
                LiveAudioBatteryPill()
            }

            if seconds > 0 {
                GlowTrendChart(points: hourlyPoints, tint: highlight, highlight: accent, height: 84)
            }

            let gridCols = Array(repeating: GridItem(.flexible(), spacing: 10), count: typeSize.isAccessibilitySize ? 1 : 2)
            LazyVGrid(columns: gridCols, spacing: 10) {
                miniMetricTile(symbol: "headphones", title: L10n.text("使用次数"),
                               value: daily.sessionCount.formatted(.number.locale(L10n.locale)),
                               detail: L10n.text("本日累计"), tint: accent)
                miniMetricTile(symbol: "waveform.path", title: L10n.text("最长一次"),
                               value: Fmt.hm(daily.longestSession),
                               detail: L10n.text("单次连续"), tint: highlight)
                miniMetricTile(symbol: "clock", title: L10n.text("平均时长"),
                               value: Fmt.hm(daily.avgSessionSeconds),
                               detail: L10n.text("单次均值"), tint: ListeningTheme.blue)
                miniMetricTile(symbol: "speaker.wave.2", title: L10n.text("平均音量"),
                               value: volume,
                               detail: previousSeconds.map { L10n.format("昨日 %@", Fmt.hm($0)) } ?? L10n.text("能量加权"),
                               tint: ListeningTheme.amber)
            }
        }
        .listeningSummaryPanel(accent, highlight: highlight, cornerRadius: 30)
    }

    private func miniMetricTile(symbol: String, title: String, value: String, detail: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Label(title, systemImage: symbol)
                .font(.caption.weight(.medium))
                .foregroundStyle(tint)
                .lineLimit(1)
            Text(value)
                .font(.system(.title3, design: .rounded, weight: .bold).monospacedDigit())
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            Text(detail)
                .font(.caption2)
                .foregroundStyle(ListeningTheme.secondary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(ListeningTheme.surface.opacity(0.55), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(ListeningTheme.border.opacity(0.42), lineWidth: 0.8)
                .allowsHitTesting(false)
        }
    }

    @ViewBuilder
    private func usedDevices(on today: String) -> some View {
        let pairs = (library?.devices ?? [])
            .map { ($0, $0.library.dailyTotals[today] ?? 0) }
            .filter { $0.1 > 0 }
            .sorted { $0.1 > $1.1 }
        let totalToday = max(1.0, pairs.reduce(0) { $0 + $1.1 })
        if !pairs.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                Label(L10n.text("今日播放设备排行"), systemImage: "chart.bar.fill")
                    .listeningSectionHeading()
                    .foregroundStyle(ListeningTheme.mint)
                ForEach(Array(pairs.enumerated()), id: \.element.0.id) { index, item in
                    let device = item.0
                    let sec = item.1
                    let pct = sec / totalToday
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 10) {
                            Text("\(index + 1)")
                                .font(.caption.weight(.bold).monospacedDigit())
                                .foregroundStyle(ListeningTheme.secondary)
                                .frame(width: 18)
                            HeadphoneIcon(device: device, model: preferences.model(for: device), size: 20,
                                          appearance: preferences.appearance(device))
                            VStack(alignment: .leading, spacing: 2) {
                                Text(preferences.name(for: device))
                                    .font(.subheadline.weight(.semibold))
                                    .lineLimit(1)
                                Text(Fmt.hm(sec))
                                    .font(.caption.monospacedDigit())
                                    .foregroundStyle(ListeningTheme.secondary)
                            }
                            Spacer()
                            Text(pct, format: .percent.precision(.fractionLength(0)))
                                .font(.caption.weight(.bold).monospacedDigit())
                                .foregroundStyle(ListeningTheme.mint)
                        }
                        Canvas { graphics, size in
                            let track = CGRect(origin: .zero, size: size)
                            graphics.fill(Path(roundedRect: track, cornerRadius: size.height * 0.5),
                                          with: .color(ListeningTheme.mint.opacity(0.14)))
                            let fillW = min(size.width, max(6, size.width * CGFloat(pct)))
                            let fillRect = CGRect(x: 0, y: 0, width: fillW, height: size.height)
                            graphics.fill(
                                Path(roundedRect: fillRect, cornerRadius: size.height * 0.5),
                                with: .linearGradient(
                                    Gradient(colors: [ListeningTheme.mint, ListeningTheme.accent]),
                                    startPoint: .zero,
                                    endPoint: CGPoint(x: size.width, y: 0)
                                )
                            )
                        }
                        .frame(height: 5)
                    }
                    .padding(.vertical, 3)
                }
            }
            .listeningPanel()
        }
    }

    private func weekCard(_ c: DeviceStats, ending now: Date) -> some View {
        let days = (-6...0).compactMap { offset -> TodayWeekChart.Day? in
            guard let date = cal.date(byAdding: .day, value: offset, to: now) else { return nil }
            // 健康读取范围之外的日期没有可比较的数据，不能当作零时长。
            let seconds: Double? = coverageStart.map({ date < $0 }) == true
                ? nil : c.library.dailyTotals[engine.dayKey(date), default: 0]
            return TodayWeekChart.Day(date: date, seconds: seconds)
        }
        let layout = typeSize >= .xxLarge
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
            : AnyLayout(HStackLayout(spacing: 10))
        return VStack(alignment: .leading, spacing: 14) {
            layout {
                VStack(alignment: .leading, spacing: 4) {
                    Label(L10n.text("近 7 天"), systemImage: "chart.bar.xaxis")
                        .listeningSectionHeading()
                        .foregroundStyle(ListeningTheme.accent)
                    if days.allSatisfy({ $0.seconds != nil }) {
                        Text(Fmt.hm(days.compactMap(\.seconds).reduce(0, +)))
                            .font(.system(.title2, design: .rounded, weight: .bold).monospacedDigit())
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if let first = c.first, first < now {
                    Button {
                        openMemory(from: c, before: now)
                    } label: {
                        Label(L10n.text("随机回顾"), systemImage: "shuffle")
                            .font(.caption.weight(.semibold))
                    }
                    .tint(ListeningTheme.accent)
                    .listeningActionStyle()
                    .buttonBorderShape(.capsule)
                }
            }
            TodayWeekChart(days: days, calendar: cal) { date in
                openDetail(for: date, from: c)
            }
        }
        .listeningPanel()
    }

    private func openMemory(from device: DeviceStats, before date: Date) {
        let today = engine.dayKey(date)
        let earlierDays = device.library.dailyTotals.keys.filter { $0 < today }
        let nextDays = earlierDays.lazy.filter { $0 != lastMemoryKey }
        guard let key = nextDays.randomElement() ?? earlierDays.first, let day = engine.dayDate(key) else { return }
        lastMemoryKey = key
        openDetail(for: day, from: device)
    }

    private func openDetail(for day: Date, from device: DeviceStats) {
        guard let interval = cal.dateInterval(of: .day, for: day) else { return }
        let stats = engine.report(for: device, in: interval.start..<interval.end)
        memory = Memory(id: engine.dayKey(day), date: day, stats: stats)
    }
}

/// 日期选择和返回锚点共用一个玻璃容器，月份名称过长或开大字号时将操作移到第二行。
private struct TodayDateControls: View {
    @Binding var day: Date
    let range: ClosedRange<Date>
    let calendar: Calendar
    let anchorTitle: String
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    var body: some View {
        Group {
            if #available(iOS 26, *), !reduceTransparency {
                GlassEffectContainer(spacing: 6) { controls }
            } else {
                controls
            }
        }
        .animation(reduceMotion ? nil : .spring(response: 0.32, dampingFraction: 0.88), value: day == range.upperBound)
    }

    private var controls: some View {
        let previous = dayButton(offset: -1, title: "前一天", symbol: "chevron.backward")
        let next = dayButton(offset: 1, title: "后一天", symbol: "chevron.forward")
        let datePicker = DatePicker(L10n.text("选择日期"), selection: $day, in: range, displayedComponents: .date)
            .datePickerStyle(.compact)
            .labelsHidden()
            .environment(\.calendar, calendar)
            .environment(\.timeZone, calendar.timeZone)
            .environment(\.locale, L10n.locale)
            .disabled(range.lowerBound == range.upperBound)
        return ViewThatFits(in: .horizontal) {
            HStack(spacing: 10) {
                previous
                datePicker
                next
                anchorButton
            }
            .fixedSize(horizontal: true, vertical: false)
            HStack(spacing: 10) {
                previous
                datePicker
                next
                anchorButton.labelStyle(.iconOnly)
            }
            .fixedSize(horizontal: true, vertical: false)
            VStack(alignment: .leading, spacing: 10) {
                datePicker
                HStack(spacing: 10) {
                    previous
                    next
                    anchorButton
                }
            }
        }
    }

    @ViewBuilder private var anchorButton: some View {
        if day != range.upperBound {
            Button { day = range.upperBound } label: {
                Label(anchorTitle, systemImage: "calendar")
                    .font(.subheadline.weight(.semibold))
            }
            .listeningActionStyle()
            .buttonBorderShape(.capsule)
            .controlSize(.large)
            .transition(.opacity)
        }
    }

    private func dayButton(offset: Int, title: String, symbol: String) -> some View {
        let target = calendar.date(byAdding: .day, value: offset, to: day)
            .map { calendar.startOfDay(for: $0) }
            .flatMap { range.contains($0) ? $0 : nil }
        return Button {
            if let target { day = target }
        } label: {
            Image(systemName: symbol)
        }
        .buttonStyle(ListeningCircleButtonStyle(size: 38))
        .foregroundStyle(target == nil ? ListeningTheme.secondary : ListeningTheme.accent)
        .opacity(target == nil ? 0.45 : 1)
        .disabled(target == nil)
        .accessibilityLabel(L10n.text(title))
    }
}

private struct TodayMoodCard: View {
    let day: Date
    let isToday: Bool
    @StateObject private var mood = MoodStore()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let calendar = Calendar(identifier: .gregorian)
        let dayKey = Fmt.dayKey(day)
        let columns = Array(repeating: GridItem(.flexible(), spacing: 6),
                            count: typeSize.isAccessibilitySize ? 2 : 5)
        VStack(alignment: .leading, spacing: 12) {
            Label(L10n.text(isToday ? "今日心情" : "当日心情"), systemImage: "face.smiling")
                .listeningSectionHeading()
                .foregroundStyle(ListeningTheme.rose)
            LazyVGrid(columns: columns, spacing: 8) {
                ForEach(Array(MoodStore.moods.enumerated()), id: \.offset) { index, choice in
                    let isSelected = mood.entries[dayKey] == index
                    Button {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        withAnimation(reduceMotion ? nil : .spring(response: 0.28, dampingFraction: 0.72)) {
                            mood.setMood(index, forDay: dayKey)
                        }
                    } label: {
                        VStack(spacing: 4) {
                            Text(choice.emoji).font(.title2)
                            Text(L10n.text(choice.label))
                                .font(.caption2.weight(isSelected ? .semibold : .regular))
                                .foregroundStyle(isSelected ? ListeningTheme.rose : ListeningTheme.secondary)
                        }
                        .padding(.vertical, 9)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(
                            isSelected ? ListeningTheme.rose.opacity(0.18) : ListeningTheme.surface.opacity(0.45),
                            in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                        )
                        .overlay {
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(isSelected ? ListeningTheme.rose.opacity(0.45) : ListeningTheme.border.opacity(0.4), lineWidth: 1)
                                .allowsHitTesting(false)
                        }
                    }
                    .buttonStyle(ListeningPressStyle())
                    .accessibilityLabel(L10n.text(choice.label))
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                }
            }
            HStack(spacing: 6) {
                ForEach((0..<7).reversed(), id: \.self) { offset in
                    let date = calendar.date(byAdding: .day, value: -offset, to: day)!
                    let key = Fmt.dayKey(date)
                    let entryIndex = mood.entries[key]
                    VStack(spacing: 3) {
                        Text(entryIndex.map { MoodStore.moods[$0].emoji } ?? "·")
                            .font(.caption)
                        Text(offset == 0 && isToday ? L10n.text("今") : "\(calendar.component(.day, from: date))")
                            .font(.caption2).foregroundStyle(ListeningTheme.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(Fmt.date(date))
                    .accessibilityValue(entryIndex.map { L10n.text(MoodStore.moods[$0].label) } ?? L10n.text("暂无数据"))
                }
            }
            .padding(.top, 2)
        }
        .listeningPanel()
    }
}

/// 大字号和窄分屏时目标环独占一行，避免挤压最重要的聆听时长。
private struct TodayProgress: View {
    let title: String
    let seconds: Double
    let comparison: String?
    let goalMinutes: Int
    let accent: Color
    let highlight: Color
    @Environment(\.listeningContentWidth) private var width
    @ScaledMetric(relativeTo: .body) private var pairedWidth: CGFloat = 332

    var body: some View {
        let paired = width >= pairedWidth
        let layout = paired
            ? AnyLayout(HStackLayout(spacing: 14))
            : AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
        layout {
            ListeningSummary(title: title, seconds: seconds, detail: comparison, tint: accent)
            if goalMinutes > 0 {
                TodayGoal(seconds: seconds, target: Double(goalMinutes) * 60, compact: paired,
                          accent: accent, highlight: highlight)
            }
        }
    }
}

private struct TodayGoal: View {
    let seconds: Double
    let target: Double
    let compact: Bool
    let accent: Color
    let highlight: Color
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var hasAppeared = false

    var body: some View {
        let fraction = seconds / target
        let progress = (hasAppeared || reduceMotion) ? min(fraction, 1) : 0
        let ringColor = fraction >= 1 ? ListeningTheme.mint : accent
        let layout = compact
            ? AnyLayout(VStackLayout(spacing: 5))
            : AnyLayout(HStackLayout(spacing: 12))

        layout {
            ZStack {
                Circle().fill(ringColor.opacity(0.06))
                Circle().stroke(ringColor.opacity(0.15), lineWidth: 6)
                Circle()
                    .trim(from: 0, to: CGFloat(progress))
                    .stroke(AngularGradient(colors: [ringColor, highlight, ringColor], center: .center),
                            style: StrokeStyle(lineWidth: 6, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(reduceMotion ? nil : .spring(response: 0.48, dampingFraction: 0.92), value: progress)
                Text(fraction, format: .percent.precision(.fractionLength(0)))
                    .font(.system(.subheadline, design: .rounded, weight: .bold).monospacedDigit())
                    .lineLimit(1)
                    .minimumScaleFactor(0.45)
                    .contentTransition(reduceMotion ? .identity : .numericText())
                    .animation(reduceMotion ? nil : .easeInOut(duration: 0.24), value: fraction)
                    .padding(8)
            }
            .frame(width: 76, height: 76)

            VStack(alignment: compact ? .center : .leading, spacing: 2) {
                Text(L10n.text("每日时长目标"))
                    .font(.caption2.weight(.medium))
                Text(Fmt.hm(target))
                    .font(.caption2.monospacedDigit())
            }
            .foregroundStyle(ListeningTheme.secondary)
            .multilineTextAlignment(compact ? .center : .leading)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(L10n.text("每日时长目标"))
        .accessibilityValue("\(Fmt.hm(seconds)) / \(Fmt.hm(target))")
        .onAppear { hasAppeared = true }
    }
}

private struct TodayWeekChart: View {
    struct Day: Identifiable {
        let date: Date
        let seconds: Double?
        var id: Date { date }
        var duration: String { seconds.map(Fmt.hm) ?? "—" }
    }

    let days: [Day]
    let calendar: Calendar
    let openDetail: (Date) -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var hasAppeared = false

    var body: some View {
        let maximum = max(days.compactMap(\.seconds).max() ?? 0, 1)
        let list = typeSize >= .xxLarge
        let layout = list
            ? AnyLayout(VStackLayout(spacing: 4))
            : AnyLayout(HStackLayout(alignment: .top, spacing: 0))
        let accent = ListeningTheme.accent
        let highlight = ListeningTheme.highlight
        layout {
            ForEach(days) { day in
                let current = day.date == days.last?.date
                Button {
                    openDetail(day.date)
                } label: {
                    if list {
                        LabeledContent(Fmt.date(day.date), value: day.duration)
                            .font(.subheadline.monospacedDigit())
                            .frame(minHeight: 44)
                            .contentShape(Rectangle())
                    } else {
                        column(day, fraction: (day.seconds ?? 0) / maximum, current: current,
                               accent: accent, highlight: highlight)
                    }
                }
                .buttonStyle(ListeningPressStyle())
                .disabled((day.seconds ?? 0) <= 0)
                .accessibilityLabel(Fmt.date(day.date))
                .accessibilityValue(day.seconds == nil ? L10n.text("暂无数据") : day.duration)
            }
        }
        .onAppear { hasAppeared = true }
    }

    private func column(_ day: Day, fraction: Double, current: Bool, accent: Color, highlight: Color) -> some View {
        let height: CGFloat = 78
        let fill = current ? [highlight, accent] : [accent.opacity(0.84), accent.opacity(0.42)]
        let progress = hasAppeared || reduceMotion ? fraction : 0
        return VStack(spacing: 6) {
            if day.seconds == nil {
                Text("—").font(.caption).foregroundStyle(ListeningTheme.secondary)
                    .frame(height: height)
            } else {
                Capsule()
                    .fill(accent.opacity(0.09))
                    .overlay(alignment: .bottom) {
                        Capsule()
                            .fill(LinearGradient(colors: fill, startPoint: .top, endPoint: .bottom))
                            .frame(height: height * CGFloat(progress))
                            .animation(reduceMotion ? nil : .easeOut(duration: 0.38), value: progress)
                    }
                    .frame(width: 17, height: height)
            }
            Text(day.date.formatted(.dateTime.weekday(.abbreviated).locale(L10n.locale)))
                .font(.caption2.weight(.medium))
                .foregroundStyle(ListeningTheme.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(calendar.component(.day, from: day.date), format: .number.locale(L10n.locale))
                .font(.caption.weight(.semibold).monospacedDigit())
                .foregroundStyle(current ? accent : ListeningTheme.text)
                .frame(minWidth: 26, minHeight: 26)
                .background(accent.opacity(current ? 0.15 : 0), in: Circle())
        }
        .frame(maxWidth: .infinity)
        .contentShape(Rectangle())
    }
}
