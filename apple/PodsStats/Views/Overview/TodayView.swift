// 「概览」标签页：逐日聆听汇总、日历切换、24 小时分布与动态卡片流。

import SwiftUI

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
    @State private var showManualSheet = false
    @AppStorage("preferences.dailyOrder") private var order = ""
    @AppStorage("preferences.dailyHidden") private var hidden = ""
    @AppStorage(ThemeChoice.autoHolidayKey) private var autoHolidayTheme = true
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.horizontalSizeClass) private var horizontalSize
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
    private var headingTitle: String { isAnchorDay ? L10n.text(source == .health ? "概览" : "导出日概览") : L10n.text("当日概览") }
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
                ListeningHeading(title: headingTitle) {
                    let _ = autoHolidayTheme
                    let effectiveTheme = preferences.theme.resolvedEffective
                    HStack(spacing: 10) {
                        if effectiveTheme.isFestival && !preferences.minimalEffects {
                            FestivalOrnamentView(theme: effectiveTheme, height: 54)
                        }
                        if #available(iOS 16.2, *), isToday {
                            ListeningLiveActivityButton()
                        }
                        if source == .health {
                            Button { showManualSheet = true } label: {
                                Image(systemName: "plus")
                            }
                            .buttonStyle(ListeningCircleButtonStyle(size: 34))
                            .accessibilityLabel(L10n.text("手动补记佩戴"))
                        }
                        NavigationLink {
                            DailyLayoutView()
                        } label: {
                            Image(systemName: "slider.horizontal.3")
                        }
                        .buttonStyle(ListeningCircleButtonStyle(size: 34))
                        .accessibilityLabel(L10n.text("整理概览"))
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
                HStack(spacing: 10) {
                    Button {
                        Task { await onRefresh() }
                    } label: {
                        Label(L10n.text("重新读取记录"), systemImage: "arrow.clockwise")
                    }
                    .listeningActionStyle(prominent: true)
                    Button(action: openDataSource) {
                        Label(L10n.text("数据来源"), systemImage: "square.and.arrow.down")
                    }
                    .listeningActionStyle()
                }
            }
            ForEach(sections) { section in
                if section == .liveWearing {
                    if isToday {
                        LiveWearingCard { showManualSheet = true }
                    }
                } else if section == .mood {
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
        .sheet(isPresented: $showManualSheet) {
            ManualSessionSheet(devices: library?.devices ?? [], defaultDate: displayedDay)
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
        case .ring:
            let sec = c.library.dailyTotals[engine.dayKey(day), default: 0]
            TodayRingCard(seconds: sec, goalMinutes: preferences.dailyLimit, isToday: isToday,
                          accent: ListeningTheme.accent, highlight: ListeningTheme.highlight)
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
        case .liveWearing, .places, .mood:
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
                let badgeSize: CGFloat = horizontalSize == .regular ? 40 : 34
                Image(systemName: "waveform.path.ecg")
                    .font(.system(size: horizontalSize == .regular ? 18 : 15, weight: .semibold))
                    .foregroundStyle(ListeningTheme.accent)
                    .frame(width: badgeSize, height: badgeSize)
                    .background(ListeningTheme.accentFill,
                                in: RoundedRectangle(cornerRadius: horizontalSize == .regular ? 12 : 10, style: .continuous))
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
        let showStarRing = !preferences.minimalEffects && preferences.homeMotion == .starRing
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

            // 居中高清设备实物图 + 首页动效舞台（音乐声波 / 星环粒子 / 极简静态）
            let isPad = horizontalSize == .regular
            if showStarRing {
                ZStack {
                    StarHaloRing(
                        tint: accent,
                        highlight: highlight,
                        animated: true,
                        size: topDeviceToday != nil ? (isPad ? 184 : 148) : (isPad ? 156 : 132)
                    )
                    if let topDeviceToday {
                        HeadphoneIcon(
                            device: topDeviceToday,
                            model: preferences.model(for: topDeviceToday),
                            size: isPad ? 64 : 54,
                            appearance: preferences.appearance(topDeviceToday)
                        )
                    } else {
                        Image(systemName: "headphones")
                            .font(.system(size: isPad ? 42 : 32, weight: .semibold))
                            .foregroundStyle(LinearGradient(colors: [accent, highlight], startPoint: .topLeading, endPoint: .bottomTrailing))
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 2)

                if let topDeviceToday {
                    Text(L10n.format("今日使用最多 · %@", preferences.name(for: topDeviceToday)))
                        .font(.caption.weight(.medium))
                        .foregroundStyle(ListeningTheme.secondary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 5)
                        .listeningGlassControl(tint: accent, selected: false)
                        .frame(maxWidth: .infinity)
                }
            } else if let topDeviceToday {
                HStack(spacing: isPad ? 22 : 16) {
                    if showWave {
                        AudioSpectrumBars(tint: accent, highlight: highlight, active: isToday)
                    }
                    HeadphoneIcon(
                        device: topDeviceToday,
                        model: preferences.model(for: topDeviceToday),
                        size: isPad ? 62 : 52,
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

            let colCount = typeSize.isAccessibilitySize ? 1 : (horizontalSize == .regular ? 4 : 2)
            let gridCols = Array(repeating: GridItem(.flexible(), spacing: 10), count: colCount)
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
            let prevWeekDate = cal.date(byAdding: .day, value: -7, to: date)
            let prevSeconds: Double? = prevWeekDate.flatMap { prev in
                if let coverageStart, prev < coverageStart { return nil }
                return c.library.dailyTotals[engine.dayKey(prev), default: 0]
            }
            return TodayWeekChart.Day(date: date, seconds: seconds, previousWeekSeconds: prevSeconds)
        }
        let layout = typeSize >= .xxLarge
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
            : AnyLayout(HStackLayout(spacing: 10))
        return VStack(alignment: .leading, spacing: 14) {
            layout {
                VStack(alignment: .leading, spacing: 4) {
                    Label(L10n.text("本周预览"), systemImage: "chart.bar.xaxis")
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
