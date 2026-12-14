// 统计页趋势折线图、音量分布与设备占比图表集合。

import Charts
import SwiftUI

private struct TrendBucket: Identifiable {
    let date: Date
    var seconds: Double
    var id: Date { date }
}

// 统计页趋势面积折线图卡片
struct ReportTrend: View {
    let library: LibraryStats
    let range: Range<Date>
    let engine: StatsEngine
    let dayCount: Int
    @State private var selected: TrendBucket?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let component: Calendar.Component = dayCount <= 120 ? .day : dayCount <= 840 ? .weekOfYear : .month
        let data = buckets(component)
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
            chart(data)
                .animation(reduceMotion ? nil : .easeInOut(duration: 0.22), value: range)
        }
        .animation(reduceMotion ? nil : .spring(response: 0.28, dampingFraction: 0.8), value: selected?.date)
        .onChange(of: range) { _ in selected = nil }
        .onChange(of: library.dailyTotals) { _ in selected = nil }
        .listeningPanel()
    }

    private func chart(_ data: [TrendBucket]) -> some View {
        let accent = ListeningTheme.mint
        return Chart {
            ForEach(data) { point in
                AreaMark(x: .value("Date", point.date), y: .value("Hours", point.seconds / 3600))
                    .interpolationMethod(.monotone)
                    .foregroundStyle(LinearGradient(colors: [accent.opacity(0.31), ListeningTheme.blue.opacity(0.04)],
                                                    startPoint: .top, endPoint: .bottom))
                LineMark(x: .value("Date", point.date), y: .value("Hours", point.seconds / 3600))
                    .interpolationMethod(.monotone)
                    .lineStyle(StrokeStyle(lineWidth: 2.6, lineCap: .round, lineJoin: .round))
                    .foregroundStyle(LinearGradient(colors: [ListeningTheme.blue, accent], startPoint: .leading, endPoint: .trailing))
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

// 统计页聆听热力日历卡片
struct ReportCalendar: View {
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
        // 扣除面板两侧内边距与列间距，优先将一年排成完整的行；拆分为显式类型避免 Debug 类型推导超时。
        let availableWidth: CGFloat = pageWidth - 32
        let monthsPerRow: Int = ([12, 6, 4] as [Int]).first { (count: Int) -> Bool in
            let w: CGFloat = CGFloat(count) * compactDaySize
            let gaps: CGFloat = CGFloat(count - 1) * 4
            return w + gaps <= availableWidth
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
