import SwiftUI

/// Local mood log, one entry per day, stored on-device only.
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
    let combined: DeviceStats?
    let devices: [DeviceStats]
    let hasLoaded: Bool
    let errorText: String?
    let lastUpdated: Date?
    let anchor: Date
    let source: ReportSource
    let coverageStart: Date?
    @Binding var selectedDay: Date?
    let onRefresh: () async -> Void
    @State private var memory: Memory?
    @State private var lastMemoryKey: String?
    @AppStorage("preferences.dailyOrder") private var order = ""
    @AppStorage("preferences.dailyHidden") private var hidden = ""
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @EnvironmentObject private var preferences: Preferences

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
        let daily = dayReport(on: day, sections: sections)
        ListeningPage(onRefresh: onRefresh, wallpaper: .today,
                      loadingMessage: hasLoaded ? nil : L10n.text("正在读取健康数据…")) {
            ListeningHeading(title: isAnchorDay ? anchorTitle : L10n.text("当日概览")) {
                if #available(iOS 16.2, *), isToday {
                    ListeningLiveActivityButton()
                }
            }
            dateNavigation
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
            if let lastUpdated {
                Label(L10n.format("更新于 %@", Fmt.updated(lastUpdated)), systemImage: "clock")
                    .font(.caption)
                    .foregroundStyle(ListeningTheme.secondary)
                    .padding(.horizontal, 6)
            }
        }
        .animation(reduceMotion ? nil : .spring(response: 0.36, dampingFraction: 0.84), value: displayedDay)
        .sheet(item: $memory) { memory in
            DayDetailView(stats: memory.stats, date: memory.date)
        }
        .onChange(of: dateRange) { range in
            // 读取范围缩短时清除失效日期，重新扩大范围也不会跳回旧选择。
            if let selectedDay, !range.contains(selectedDay) { self.selectedDay = nil }
        }
    }

    private var dateNavigation: some View {
        let selection = Binding(get: { displayedDay }, set: selectDay)
        let datePicker = DatePicker(L10n.text("选择日期"), selection: selection, in: dateRange, displayedComponents: .date)
            .datePickerStyle(.compact)
            .labelsHidden()
            .environment(\.calendar, cal)
            .environment(\.timeZone, cal.timeZone)
            .environment(\.locale, L10n.locale)
            .disabled(dateRange.lowerBound == dateRange.upperBound)
        let previous = dayButton(offset: -1, title: "前一天", symbol: "chevron.backward")
        let next = dayButton(offset: 1, title: "后一天", symbol: "chevron.forward")
        let pill = HStack(spacing: 2) {
            previous
            datePicker
            next
        }
        .padding(.horizontal, 6)
        .listeningGlassControl()

        return ViewThatFits(in: .horizontal) {
            HStack(spacing: 10) {
                pill
                if !isAnchorDay { backToAnchorButton }
            }
            .fixedSize(horizontal: true, vertical: false)
            VStack(alignment: .leading, spacing: 8) {
                pill
                if !isAnchorDay { backToAnchorButton }
            }
        }
    }

    private var backToAnchorButton: some View {
        Button {
            selectedDay = nil
        } label: {
            Label(anchorTitle, systemImage: "calendar")
                .font(.subheadline.weight(.medium))
        }
        .listeningActionStyle()
    }

    private func dayButton(offset: Int, title: String, symbol: String) -> some View {
        let target = cal.date(byAdding: .day, value: offset, to: displayedDay)
            .map { cal.startOfDay(for: $0) }
            .flatMap { dateRange.contains($0) ? $0 : nil }
        return Button {
            if let target { selectDay(target) }
        } label: {
            Image(systemName: symbol)
                .font(.subheadline.weight(.semibold))
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .foregroundStyle(target == nil ? ListeningTheme.secondary : ListeningTheme.accent)
        .disabled(target == nil)
        .accessibilityLabel(L10n.text(title))
    }

    private func selectDay(_ value: Date) {
        let day = cal.startOfDay(for: value)
        guard dateRange.contains(day) else { return }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        selectedDay = day == dateRange.upperBound ? nil : day
    }

    private func dayReport(on day: Date, sections: [DailySection]) -> DeviceStats? {
        guard let combined, sections.contains(.overview) || sections.contains(.timeline),
              let interval = cal.dateInterval(of: .day, for: day) else { return nil }
        return engine.report(for: combined, in: interval.start..<interval.end)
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
        let volume = c.library.avgDb(onDay: dayKey).map { String(format: "%.1f dB", $0) } ?? "—"
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 14))
            : AnyLayout(HStackLayout(spacing: 16))

        return VStack(alignment: .leading, spacing: 14) {
            layout {
                ListeningSummary(title: L10n.text(isToday ? "今日聆听" : "当日聆听"),
                                 seconds: seconds, detail: comparison, tint: ListeningTheme.rose)
                if source == .health && preferences.dailyLimit > 0 {
                    TodayGoal(seconds: seconds, target: Double(preferences.dailyLimit) * 60,
                              compact: !typeSize.isAccessibilitySize)
                }
            }
            ListeningActivityStrip(hourly: daily.library.hourlyTotals, tint: ListeningTheme.rose,
                                   highlight: ListeningTheme.amber)
            ListeningMetrics(values: [
                (L10n.text("当日次数"), "\(daily.sessionCount)"),
                (L10n.text("当日均量"), volume),
                (L10n.text("前一日总计"), previousSeconds.map(Fmt.hm) ?? "—")
            ])
        }
        .listeningSummaryPanel(ListeningTheme.rose, highlight: ListeningTheme.amber)
    }

    @ViewBuilder
    private func usedDevices(on today: String) -> some View {
        let usedToday = devices.filter { ($0.library.dailyTotals[today] ?? 0) > 0 }
        if !usedToday.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Label(L10n.text("当日设备"), systemImage: "headphones")
                    .listeningSectionHeading()
                    .foregroundStyle(ListeningTheme.mint)
                    .padding(.bottom, 2)
                ForEach(Array(usedToday.enumerated()), id: \.element.id) { index, device in
                    if index > 0 { Divider() }
                    let row = typeSize.isAccessibilitySize
                        ? AnyLayout(VStackLayout(alignment: .leading, spacing: 6))
                        : AnyLayout(HStackLayout(spacing: 12))
                    row {
                        Label(preferences.name(for: device), systemImage: Fmt.symbol(for: device.displayName))
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Text(Fmt.hm(device.library.dailyTotals[today] ?? 0))
                            .font(.subheadline.weight(.semibold).monospacedDigit())
                            .foregroundStyle(ListeningTheme.secondary)
                    }
                    .padding(.vertical, 6)
                    .accessibilityElement(children: .combine)
                }
            }
            .listeningPanel()
        }
    }

    private func weekCard(_ c: DeviceStats, ending now: Date) -> some View {
        var calendar = cal
        calendar.locale = L10n.locale
        let today = engine.dayKey(now)
        let labels = calendar.shortStandaloneWeekdaySymbols
        let days: [(label: String, seconds: Double)] = (0..<7).map { i in
            let d = cal.date(byAdding: .day, value: i - 6, to: now)!
            return (labels[cal.component(.weekday, from: d) - 1],
                    c.library.dailyTotals[engine.dayKey(d)] ?? 0)
        }
        return VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                Label(L10n.text("近 7 天"), systemImage: "chart.bar.xaxis")
                    .listeningSectionHeading()
                    .foregroundStyle(ListeningTheme.mint)
                Spacer()
                if c.library.dailyTotals.keys.contains(where: { $0 < today }) {
                    Button {
                        openMemory(from: c, before: now)
                    } label: {
                        Label(L10n.text("随机回顾"), systemImage: "shuffle")
                            .font(.caption.weight(.semibold))
                    }
                    .tint(ListeningTheme.mint)
                    .listeningActionStyle()
                    .buttonBorderShape(.capsule)
                }
            }
            TodayWeekChart(days: days)
        }
        .listeningPanel()
    }

    private func openMemory(from device: DeviceStats, before date: Date) {
        let today = engine.dayKey(date)
        let earlierDays = device.library.dailyTotals.keys.filter { $0 < today }
        let nextDays = earlierDays.filter { $0 != lastMemoryKey }
        guard let key = nextDays.randomElement() ?? earlierDays.first,
              let day = engine.dayDate(key),
              let interval = engine.calendar.dateInterval(of: .day, for: day) else { return }
        let stats = engine.report(for: device, in: interval.start..<interval.end)
        lastMemoryKey = key
        memory = Memory(id: key, date: day, stats: stats)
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
                    VStack(spacing: 3) {
                        Text(mood.entries[key].map { MoodStore.moods[$0].emoji } ?? "·")
                            .font(.caption)
                        Text(offset == 0 && isToday ? L10n.text("今") : "\(calendar.component(.day, from: date))")
                            .font(.caption2).foregroundStyle(ListeningTheme.secondary)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .padding(.top, 2)
        }
        .listeningPanel()
    }
}

private struct TodayGoal: View {
    let seconds: Double
    let target: Double
    let compact: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var hasAppeared = false

    var body: some View {
        let fraction = seconds / target
        let progress = (hasAppeared || reduceMotion) ? min(fraction, 1) : 0
        let layout = compact
            ? AnyLayout(VStackLayout(spacing: 5))
            : AnyLayout(HStackLayout(spacing: 12))

        layout {
            ZStack {
                if fraction >= 1 && !reduceMotion {
                    Circle()
                        .stroke(ListeningTheme.mint.opacity(0.32), lineWidth: 8)
                        .blur(radius: 3)
                }
                Circle().stroke(ListeningTheme.amber.opacity(0.20), lineWidth: 5.5)
                Circle()
                    .trim(from: 0, to: CGFloat(progress))
                    .stroke(AngularGradient(colors: fraction >= 1
                                            ? [ListeningTheme.mint, ListeningTheme.blue, ListeningTheme.mint]
                                            : [ListeningTheme.amber, ListeningTheme.rose, ListeningTheme.amber],
                                            center: .center),
                            style: StrokeStyle(lineWidth: 5.5, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(reduceMotion ? nil : .spring(response: 0.55, dampingFraction: 0.8), value: progress)
                Text(fraction, format: .percent.precision(.fractionLength(0)))
                    .font(.caption.weight(.bold).monospacedDigit())
                    .lineLimit(1)
                    .minimumScaleFactor(0.65)
                    .contentTransition(reduceMotion ? .identity : .numericText())
                    .padding(8)
            }
            .frame(width: 64, height: 64)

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
    let days: [(label: String, seconds: Double)]
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var hasAppeared = false

    var body: some View {
        let maximum = max(days.map(\.seconds).max() ?? 0, 1)
        let height: CGFloat = 76
        if typeSize.isAccessibilitySize {
            VStack(spacing: 9) {
                ForEach(Array(days.enumerated()), id: \.offset) { _, day in
                    LabeledContent(day.label, value: Fmt.hm(day.seconds))
                        .font(.subheadline.monospacedDigit())
                }
            }
        } else {
            HStack(alignment: .top, spacing: 8) {
                ForEach(Array(days.enumerated()), id: \.offset) { index, day in
                    let isCurrent = index == days.count - 1
                    let fraction = (hasAppeared || reduceMotion) ? day.seconds / maximum : 0
                    let tint = isCurrent ? ListeningTheme.rose : ListeningTheme.mint
                    let tip = isCurrent ? ListeningTheme.amber : ListeningTheme.blue
                    VStack(spacing: 7) {
                        Capsule()
                            .fill(tint.opacity(0.13))
                            .overlay(alignment: .bottom) {
                                Capsule()
                                    .fill(LinearGradient(colors: [tip, tint], startPoint: .top, endPoint: .bottom))
                                    .frame(height: height * CGFloat(fraction))
                                    .animation(reduceMotion ? nil : .easeOut(duration: 0.4), value: fraction)
                            }
                            .frame(width: 16, height: height)
                        Text(day.label)
                            .font(.caption2.weight(isCurrent ? .semibold : .regular))
                            .foregroundStyle(isCurrent ? ListeningTheme.text : ListeningTheme.secondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    }
                    .frame(maxWidth: .infinity)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(day.label)
                    .accessibilityValue(Fmt.hm(day.seconds))
                }
            }
            .onAppear { hasAppeared = true }
        }
    }
}
