import Charts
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
    let devices: [DeviceStats]
    let anchor: Date
    let revision: Date?
    @Binding var selectedID: String
    let onRefresh: () async -> Void
    @State private var period = ReportPeriod.month
    @State private var from = Date()
    @State private var through = Date()
    @State private var report: DeviceStats?
    @State private var previous = 0.0
    @State private var share = 0.0
    @State private var day: Day?
    @State private var showShare = false
    @EnvironmentObject private var preferences: Preferences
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

    private struct Request: Equatable {
        let device: String
        let range: Range<Date>
        let refresh: Date?
        let period: ReportPeriod
    }

    var body: some View {
        ListeningPage(onRefresh: onRefresh) {
            ListeningHeading(title: L10n.text("聆听报告"))
            if let combined, let first = combined.first {
                let device = devices.first { $0.id == selectedID } ?? combined
                let range = bounds(device: device)
                let request = Request(device: device.id, range: range, refresh: revision, period: period)
                filters(device: device, earliest: first)
                Group {
                    if let report {
                        reportContent(report, lifetime: device, range: range)
                    } else {
                        ProgressView().frame(maxWidth: .infinity).listeningPanel()
                    }
                }
                .task(id: request) { await load(device, range: range) }
            } else {
                ListeningEmptyState(title: L10n.text("暂无统计"), symbol: "chart.bar")
            }
        }
        .fullScreenCover(item: $day) { day in
            DayDetailView(stats: day.stats, date: day.date)
        }
        .sheet(isPresented: $showShare) {
            if let report {
                ShareReportView(report: report, title: preferences.name(for: report),
                                lifetime: devices.first { $0.id == report.id } ?? combined ?? report)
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

    private func load(_ device: DeviceStats, range: Range<Date>) async {
        let engine = self.engine
        let sourceDevices = devices
        let isAll = period == .all
        let days = dayCount(range)
        report = nil
        let worker = Task.detached(priority: .userInitiated) {
            let current = isAll ? device : engine.report(for: device, in: range)
            let priorStart = engine.calendar.date(byAdding: .day, value: -days, to: range.lowerBound)!
            let prior = isAll ? 0 : engine.seconds(for: device, in: priorStart..<range.lowerBound)
            let total = device.id.isEmpty ? 0 : sourceDevices.reduce(0) {
                $0 + (isAll ? $1.totalSeconds : engine.seconds(for: $1, in: range))
            }
            return (current, prior, total == 0 ? 0 : current.totalSeconds / total)
        }
        let (current, prior, fraction) = await worker.value
        guard !Task.isCancelled else { return }
        previous = prior
        share = fraction
        report = current
    }

    private func dayCount(_ range: Range<Date>) -> Int {
        let calendar = engine.calendar
        let last = calendar.startOfDay(for: range.upperBound.addingTimeInterval(-0.001))
        return max(1, (calendar.dateComponents([.day], from: range.lowerBound, to: last).day ?? 0) + 1)
    }

    private func filters(device: DeviceStats, earliest: Date) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Menu {
                Picker(L10n.text("耳机"), selection: $selectedID) {
                    Text(L10n.text("全部耳机")).tag("")
                    ForEach(devices.sorted { ($0.last ?? .distantPast) > ($1.last ?? .distantPast) }) { device in
                        Text(preferences.name(for: device)).tag(device.id)
                    }
                }
            } label: {
                HStack(spacing: 12) {
                    HeadphoneIcon(device: device, model: preferences.model(for: device), size: 24)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(preferences.name(for: device)).font(.headline).foregroundStyle(ListeningTheme.text)
                        if let first = device.first, let last = device.last {
                            Text("\(Fmt.date(first)) – \(Fmt.date(last))")
                                .font(.caption).foregroundStyle(ListeningTheme.secondary)
                        }
                    }
                    Spacer()
                    Image(systemName: "chevron.up.chevron.down").font(.caption)
                }
            }
            ScrollView(.horizontal, showsIndicators: false) {
                if #available(iOS 26, *) {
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
                .buttonStyle(.plain)
                .accessibilityAddTraits(period == option ? .isSelected : [])
            }
        }
    }

    @ViewBuilder
    private func periodLabel(_ option: ReportPeriod) -> some View {
        let selected = period == option
        let label = Text(option.title)
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(selected ? ListeningTheme.accent : ListeningTheme.secondary)
            .padding(.horizontal, 12)
            .frame(minHeight: 44)
            .contentShape(Capsule())
        if #available(iOS 26, *) {
            let glass = selected ? Glass.regular.tint(ListeningTheme.accent.opacity(0.16)) : .regular
            label.glassEffect(glass.interactive(), in: .capsule)
        } else {
            label.background(selected ? ListeningTheme.accentFill : ListeningTheme.background, in: Capsule())
        }
    }

    @ViewBuilder
    private func reportContent(_ current: DeviceStats, lifetime: DeviceStats, range: Range<Date>) -> some View {
        let lastDay = range.upperBound.addingTimeInterval(-0.001)
        HStack(alignment: .top, spacing: 10) {
            ListeningSummary(title: L10n.text("累计聆听"), seconds: current.totalSeconds,
                             detail: "\(Fmt.date(range.lowerBound)) – \(Fmt.date(lastDay))")
            if current.totalSeconds > 0 {
                Button { showShare = true } label: {
                    Label(L10n.text("分享报告"), systemImage: "square.and.arrow.up")
                        .labelStyle(.iconOnly)
                        .frame(minWidth: 25, minHeight: 25)
                }
                .listeningActionStyle()
                .buttonBorderShape(.capsule)
                .controlSize(.large)
            }
        }
        if previous > 0 {
            let difference = (current.totalSeconds - previous) / previous
            let comparison = (difference >= 0 ? "+" : "") + difference.formatted(.percent.precision(.fractionLength(0)))
            Label(L10n.text("与上一周期相比") + " " + comparison,
                  systemImage: difference >= 0 ? "arrow.up.right" : "arrow.down.right")
                .font(.subheadline).foregroundStyle(ListeningTheme.accent)
        }
        if current.totalSeconds > 0 {
            ListeningMetrics(values: [
                (L10n.text("佩戴次数"), "\(current.sessionCount)"),
                (L10n.text("平均每次"), Fmt.hm(current.avgSessionSeconds)),
                (L10n.text("最长一次"), Fmt.hm(current.longestSession)),
                (L10n.text("日均时长"), Fmt.hm(current.totalSeconds / Double(dayCount(range)))),
                (L10n.text("活跃天数"), "\(current.activeDayCount) / \(dayCount(range))"),
                (L10n.text("活跃日均"), Fmt.hm(current.activeDayAverage))
            ])
            .listeningPanel()
            ReportTrend(library: current.library, range: range, engine: engine, dayCount: dayCount(range))
            ReportCalendar(stats: current, range: range, engine: engine, dayCount: dayCount(range)) { date in
                let end = engine.calendar.date(byAdding: .day, value: 1, to: date)!
                day = Day(date: date, stats: engine.report(for: current, in: date..<end))
            }
            rhythm(current.library)
            volume(current)
            records(current)
            if share > 0 {
                ListeningRecord(title: L10n.text("本期设备占比"), value: share.formatted(.percent.precision(.fractionLength(0))),
                                detail: L10n.text("占各耳机时长之和")).listeningPanel()
            }
        } else {
            ListeningEmptyState(title: L10n.text("此周期暂无记录"), symbol: "calendar.badge.exclamationmark")
        }
        if period != .all {
            Button { period = .all } label: {
                DurationPanel(title: L10n.text("历史总时长"), seconds: lifetime.totalSeconds, symbol: "clock.arrow.circlepath")
            }
            .buttonStyle(.plain)
        }
        PersonaPanel(stats: lifetime)
    }

    private func rhythm(_ library: LibraryStats) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(L10n.text("聆听节奏")).font(.headline)
            HourlyRing(hourly: library.hourlyTotals).frame(maxWidth: .infinity)
            HourlyBars(hourly: library.hourlyTotals, height: 48)
            if let part = ListeningPersona.busiestPart(library.hourlyTotals) {
                Text(L10n.text(part.label) + " · " + part.share.formatted(.percent.precision(.fractionLength(0))))
                    .font(.subheadline).foregroundStyle(ListeningTheme.secondary)
            }
            Text(L10n.text("按星期汇总")).font(.subheadline.weight(.semibold))
            let weekday = localizedCalendar.shortStandaloneWeekdaySymbols
            let days = [2, 3, 4, 5, 6, 7, 1].map { (weekday[$0 - 1], library.weekdayTotals[$0, default: 0]) }
            ListeningBars(data: days, height: 48)
        }
        .listeningPanel()
    }

    private func volume(_ current: DeviceStats) -> some View {
        VStack(alignment: .leading, spacing: 11) {
            Text(L10n.text("音量分布")).font(.headline)
            VolumeBadge(avgDb: current.avgDb)
            VolumeScale(db: current.avgDb)
            Text(String(format: "%.0f%% ≥ 80 dB", current.ge80Percent))
                .font(.caption).foregroundStyle(ListeningTheme.secondary)
            ForEach(Array(current.library.volumeBuckets.enumerated()), id: \.offset) { index, bucket in
                let share = bucket.seconds / current.totalSeconds
                HStack {
                    Text(bucket.label).frame(width: 52, alignment: .leading)
                    ProgressView(value: share).tint(index >= 3 ? ListeningTheme.warning : ListeningTheme.accent)
                        .accessibilityHidden(true)
                    Text(share.formatted(.percent.precision(.fractionLength(0)))).frame(width: 42, alignment: .trailing)
                }
                .font(.caption.monospacedDigit())
                .accessibilityElement(children: .combine)
            }
        }
        .listeningPanel()
    }

    private func records(_ current: DeviceStats) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(L10n.text("本期纪录")).font(.headline)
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
    @State private var selected: TrendBucket?

    var body: some View {
        let component: Calendar.Component = dayCount <= 120 ? .day : dayCount <= 840 ? .weekOfYear : .month
        let data = buckets(component)
        VStack(alignment: .leading, spacing: 12) {
            Text(L10n.text("聆听趋势")).font(.headline)
            Text(L10n.text(component == .day ? "按日" : component == .weekOfYear ? "按周" : "按月") + " · "
                 + L10n.text("峰值") + " " + Fmt.hm(data.map(\.seconds).max() ?? 0))
                .font(.caption).foregroundStyle(ListeningTheme.secondary)
            Chart {
                ForEach(data) { point in
                    AreaMark(x: .value("Date", point.date), y: .value("Hours", point.seconds / 3600))
                        .interpolationMethod(.monotone)
                        .foregroundStyle(LinearGradient(colors: [ListeningTheme.accent.opacity(0.30), ListeningTheme.accent.opacity(0.02)],
                                                        startPoint: .top, endPoint: .bottom))
                    LineMark(x: .value("Date", point.date), y: .value("Hours", point.seconds / 3600))
                        .interpolationMethod(.monotone).foregroundStyle(ListeningTheme.accent)
                }
                if let selected {
                    RuleMark(x: .value("Date", selected.date)).foregroundStyle(ListeningTheme.secondary)
                    PointMark(x: .value("Date", selected.date), y: .value("Hours", selected.seconds / 3600))
                        .foregroundStyle(ListeningTheme.accent)
                }
            }
            .frame(height: 145)
            .chartYAxisLabel("h")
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
            if let selected {
                Text("\(Fmt.date(selected.date)) · \(Fmt.hm(selected.seconds))").font(.footnote)
            }
        }
        .onChange(of: range) { _ in selected = nil }
        .onChange(of: library.dailyTotals) { _ in selected = nil }
        .listeningPanel()
    }

    private func highlight(_ data: [TrendBucket], x: CGFloat, proxy: ChartProxy) {
        if let date: Date = proxy.value(atX: x) {
            selected = data.min { abs($0.date.timeIntervalSince(date)) < abs($1.date.timeIntervalSince(date)) }
        }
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
        let columns = Array(repeating: GridItem(.flexible(), spacing: 4), count: monthMode ? 12 : 7)
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text(L10n.text("聆听日历")).font(.headline)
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
                    let rows = Array(repeating: GridItem(.fixed(21), spacing: 3), count: 7)
                    LazyHGrid(rows: rows, spacing: 3) {
                        ForEach(0..<offset, id: \.self) { _ in Color.clear.frame(width: 21) }
                        ForEach(cells) { cell in cellView(cell, values: nonzero).frame(width: 21) }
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
                .foregroundStyle(level >= 3 ? (colorScheme == .dark ? Color.black : Color.white) : ListeningTheme.text)
                .frame(maxWidth: .infinity, minHeight: monthMode ? 29 : compact ? 21 : 39)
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
                Text(L10n.text("每次佩戴")).font(.headline)
                ForEach(Array((stats.library.dailySessions[StatsEngine().dayKey(date)] ?? []).enumerated()), id: \.offset) { _, session in
                    ListeningRecord(title: "\(Fmt.time(session.start)) – \(Fmt.time(session.end))",
                                    value: Fmt.hm(session.duration), detail: session.deviceName).listeningPanel()
                }
            }
            .navigationTitle(Fmt.date(date))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(L10n.text("关闭")) { dismiss() }
                }
            }
        }
    }
}
