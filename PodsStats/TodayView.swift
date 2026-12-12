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
    let onRefresh: () async -> Void
    @State private var memory: Memory?
    @State private var lastMemoryKey: String?
    @AppStorage("preferences.dailyOrder") private var order = ""
    @AppStorage("preferences.dailyHidden") private var hidden = ""
    @Environment(\.dynamicTypeSize) private var typeSize
    @EnvironmentObject private var preferences: Preferences

    private var cal: Calendar { Calendar(identifier: .gregorian) }
    private let engine = StatsEngine()

    private struct Memory: Identifiable {
        let id: String
        let date: Date
        let stats: DeviceStats
    }

    var body: some View {
        let now = anchor
        let hiddenSections = Set(hidden.split(separator: ","))
        let sections = DailySection.ordered(order).filter { !hiddenSections.contains(Substring($0.rawValue)) }
        let daily = dayReport(now: now, sections: sections)
        ListeningPage(onRefresh: onRefresh, wallpaper: .today) {
            ListeningHeading(title: L10n.text(source == .health ? "今天" : "导出日概览"), subtitle: Fmt.date(now))
            AvailableReleaseBanner()
            if let errorText {
                ListeningEmptyState(title: L10n.text("健康数据读取失败"), symbol: "exclamationmark.triangle",
                                    detail: errorText)
            }
            if !hasLoaded {
                ProgressView(L10n.text("正在读取健康数据…"))
                    .tint(ListeningTheme.accent)
                    .listeningPanel()
            } else if errorText == nil {
                if combined == nil {
                    ListeningEmptyState(title: L10n.text("暂无耳机聆听记录"),
                                        detail: L10n.text("请在「设置 → 隐私与安全性 → 健康 → PodsStats」检查「耳机音频暴露」权限。"),
                                        tint: ListeningTheme.rose)
                }
            }
            ForEach(sections) { section in
                if section == .mood {
                    if source == .health { TodayMoodCard(now: now) }
                } else if let combined {
                    content(combined, daily: daily, now: now, section: section)
                }
            }
            if let lastUpdated {
                Label(L10n.format("更新于 %@", Fmt.updated(lastUpdated)), systemImage: "clock")
                    .font(.caption)
                    .foregroundStyle(ListeningTheme.secondary)
            }
            if #available(iOS 16.2, *), source == .health {
                ListeningLiveActivityButton()
            }
            if source == .health {
                ListeningPlacesButton(today: now, seconds: combined.map { $0.library.dailyTotals[Fmt.dayKey(now), default: 0] })
            }
        }
        .sheet(item: $memory) { memory in
            DayDetailView(stats: memory.stats, date: memory.date)
        }
    }

    private func dayReport(now: Date, sections: [DailySection]) -> DeviceStats? {
        guard let combined, sections.contains(.overview) || sections.contains(.timeline),
              let interval = cal.dateInterval(of: .day, for: now) else { return nil }
        return engine.report(for: combined, in: interval.start..<interval.end)
    }

    @ViewBuilder
    private func content(_ c: DeviceStats, daily: DeviceStats?, now: Date, section: DailySection) -> some View {
        switch section {
        case .overview:
            if let daily { overview(c, now: now, daily: daily) }
        case .timeline:
            if let daily {
                VStack(alignment: .leading, spacing: 10) {
                    Label(L10n.text("24 小时分布"), systemImage: "waveform.path")
                        .listeningSectionHeading()
                        .foregroundStyle(ListeningTheme.blue)
                    DailyTimeline(stats: daily, showsSessions: false)
                    let sessions = daily.library.dailySessions[Fmt.dayKey(now), default: []]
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
            weekCard(c, ending: now)
        case .devices:
            usedDevices(on: Fmt.dayKey(now))
        case .mood:
            EmptyView()
        }
    }

    private func overview(_ c: DeviceStats, now: Date, daily: DeviceStats) -> some View {
        let today = Fmt.dayKey(now)
        let yesterdayDate = cal.date(byAdding: .day, value: -1, to: now)!
        let yesterday = Fmt.dayKey(yesterdayDate)
        let todaySec = c.library.dailyTotals[today] ?? 0
        let yestSec = c.library.dailyTotals[yesterday] ?? 0
        let diff = todaySec - yestSec
        let comparison = diff == 0 ? nil : L10n.format(diff > 0 ? "比昨天多 %@" : "比昨天少 %@", Fmt.hm(abs(diff)))
        let volume = c.library.avgDb(onDay: today).map { String(format: "%.1f dB", $0) } ?? "—"
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 14))
            : AnyLayout(HStackLayout(spacing: 16))

        return VStack(alignment: .leading, spacing: 14) {
            layout {
                ListeningSummary(title: L10n.text(source == .health ? "今日聆听" : "当日聆听"),
                                 seconds: todaySec, detail: comparison, tint: ListeningTheme.rose)
                if source == .health && preferences.dailyLimit > 0 {
                    TodayGoal(seconds: todaySec, target: Double(preferences.dailyLimit) * 60,
                              compact: !typeSize.isAccessibilitySize)
                }
            }
            ListeningActivityStrip(hourly: daily.library.hourlyTotals, tint: ListeningTheme.rose,
                                   highlight: ListeningTheme.amber)
            ListeningMetrics(values: [
                (L10n.text("当日次数"), "\(daily.sessionCount)"),
                (L10n.text("当日均量"), volume),
                (L10n.text("前一日总计"), Fmt.hm(yestSec))
            ])
        }
        .listeningSummaryPanel(ListeningTheme.rose, highlight: ListeningTheme.amber)
    }

    @ViewBuilder
    private func usedDevices(on today: String) -> some View {
        let usedToday = devices.filter { ($0.library.dailyTotals[today] ?? 0) > 0 }
        if !usedToday.isEmpty {
            VStack(alignment: .leading, spacing: 0) {
                Label(L10n.text("当日设备"), systemImage: "headphones")
                    .listeningSectionHeading()
                    .foregroundStyle(ListeningTheme.mint)
                    .padding(.bottom, 6)
                ForEach(usedToday) { device in
                    Divider()
                    let row = typeSize.isAccessibilitySize
                        ? AnyLayout(VStackLayout(alignment: .leading, spacing: 6))
                        : AnyLayout(HStackLayout(spacing: 10))
                    row {
                        Label(preferences.name(for: device), systemImage: Fmt.symbol(for: device.displayName))
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Text(Fmt.hm(device.library.dailyTotals[today] ?? 0))
                            .font(.subheadline.weight(.medium).monospacedDigit())
                            .foregroundStyle(ListeningTheme.secondary)
                    }
                    .padding(.vertical, 10)
                    .accessibilityElement(children: .combine)
                }
            }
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
                    c.library.dailyTotals[Fmt.dayKey(d)] ?? 0)
        }
        return VStack(alignment: .leading, spacing: 12) {
            Label(L10n.text("近 7 天"), systemImage: "chart.bar.xaxis")
                .listeningSectionHeading()
                .foregroundStyle(ListeningTheme.mint)
            TodayWeekChart(days: days)
            if c.library.dailyTotals.keys.contains(where: { $0 < today }) {
                Button {
                    openMemory(from: c, before: now)
                } label: {
                    Label(L10n.text("随机回顾"), systemImage: "shuffle")
                }
                .tint(ListeningTheme.mint)
                .listeningActionStyle()
            }
        }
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
    let now: Date
    @StateObject private var mood = MoodStore()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let calendar = Calendar(identifier: .gregorian)
        let today = Fmt.dayKey(now)
        let columns = Array(repeating: GridItem(.flexible(), spacing: 6),
                            count: typeSize.isAccessibilitySize ? 2 : 5)
        VStack(alignment: .leading, spacing: 10) {
            Label(L10n.text("今日心情"), systemImage: "face.smiling")
                .listeningSectionHeading()
                .foregroundStyle(ListeningTheme.rose)
            LazyVGrid(columns: columns, spacing: 6) {
                ForEach(Array(MoodStore.moods.enumerated()), id: \.offset) { index, choice in
                    let isSelected = mood.entries[today] == index
                    Button {
                        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.18)) {
                            mood.setMood(index, forDay: today)
                        }
                    } label: {
                        VStack(spacing: 3) {
                            Text(choice.emoji).font(.title2)
                            Text(L10n.text(choice.label))
                                .font(.caption2)
                                .foregroundStyle(isSelected ? ListeningTheme.rose : ListeningTheme.secondary)
                        }
                        .padding(.vertical, 8)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(isSelected ? ListeningTheme.rose.opacity(0.15) : ListeningTheme.surface,
                                    in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                    .buttonStyle(ListeningPressStyle())
                    .accessibilityLabel(L10n.text(choice.label))
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                }
            }
            HStack(spacing: 6) {
                ForEach((0..<7).reversed(), id: \.self) { offset in
                    let day = calendar.date(byAdding: .day, value: -offset, to: now)!
                    let key = Fmt.dayKey(day)
                    VStack(spacing: 2) {
                        Text(mood.entries[key].map { MoodStore.moods[$0].emoji } ?? "·")
                            .font(.caption)
                        Text(offset == 0 ? L10n.text("今") : "\(calendar.component(.day, from: day))")
                            .font(.caption2).foregroundStyle(ListeningTheme.secondary)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
        }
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
                Circle().stroke(ListeningTheme.amber.opacity(0.2), lineWidth: 5)
                Circle()
                    .trim(from: 0, to: CGFloat(progress))
                    .stroke(AngularGradient(colors: [ListeningTheme.amber, ListeningTheme.rose, ListeningTheme.amber],
                                            center: .center),
                            style: StrokeStyle(lineWidth: 5, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(reduceMotion ? nil : .easeOut(duration: 0.45), value: progress)
                Text(fraction, format: .percent.precision(.fractionLength(0)))
                    .font(.caption.weight(.semibold).monospacedDigit())
                    .lineLimit(1)
                    .minimumScaleFactor(0.65)
                    .padding(8)
            }
            .frame(width: 62, height: 62)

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
