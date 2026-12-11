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
    @StateObject private var mood = MoodStore()
    @AppStorage("preferences.dailyOrder") private var order = ""
    @AppStorage("preferences.dailyHidden") private var hidden = ""
    @Environment(\.dynamicTypeSize) private var typeSize
    @EnvironmentObject private var preferences: Preferences

    private var cal: Calendar { Calendar(identifier: .gregorian) }
    private let engine = StatsEngine()

    var body: some View {
        let now = anchor
        ListeningPage(onRefresh: onRefresh, wallpaper: .today) {
            ListeningHeading(title: L10n.text(source == .health ? "今天" : "导出日概览"), subtitle: Fmt.date(now))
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
                                        detail: L10n.text("请在「设置 → 隐私与安全性 → 健康 → PodsStats」检查「耳机音频暴露」权限。"))
                }
            }
            ForEach(DailySection.ordered(order).filter { !hidden.split(separator: ",").contains(Substring($0.rawValue)) }) { section in
                if section == .mood {
                    if source == .health { moodCard(now: now) }
                } else if let combined {
                    content(combined, now: now, section: section)
                }
            }
            if let lastUpdated {
                Label(L10n.format("更新于 %@", Fmt.updated(lastUpdated)), systemImage: "clock")
                    .font(.caption)
                    .foregroundStyle(ListeningTheme.secondary)
            }
        }
    }

    @ViewBuilder
    private func content(_ c: DeviceStats, now: Date, section: DailySection) -> some View {
        let start = cal.startOfDay(for: now)
        let end = cal.date(byAdding: .day, value: 1, to: start)!
        switch section {
        case .overview:
            overview(c, now: now, daily: engine.report(for: c, in: start..<end))
        case .timeline:
            let daily = engine.report(for: c, in: start..<end)
            DailyTimeline(stats: daily, showsSessions: false)
        case .week:
            weekCard(c, ending: now)
        case .devices:
            usedDevices(on: Fmt.dayKey(now))
        case .mood:
            EmptyView()
        }
    }

    @ViewBuilder
    private func overview(_ c: DeviceStats, now: Date, daily: DeviceStats) -> some View {
        let today = Fmt.dayKey(now)
        let yesterdayDate = cal.date(byAdding: .day, value: -1, to: now)!
        let yesterday = Fmt.dayKey(yesterdayDate)
        let todaySec = c.library.dailyTotals[today] ?? 0
        let yestSec = c.library.dailyTotals[yesterday] ?? 0
        let diff = todaySec - yestSec
        let comparison = diff == 0 ? nil : L10n.format(diff > 0 ? "比昨天多 %@" : "比昨天少 %@", Fmt.hm(abs(diff)))
        let volume = c.library.avgDb(onDay: today).map { String(format: "%.1f dB", $0) } ?? "—"

        VStack(alignment: .leading, spacing: 14) {
            ListeningSummary(title: L10n.text(source == .health ? "今日聆听" : "当日聆听"),
                             seconds: todaySec, detail: comparison)
            Divider()
            ListeningMetrics(values: [
                (L10n.text("当日次数"), "\(daily.sessionCount)"),
                (L10n.text("当日均量"), volume),
                (L10n.text("前一日总计"), Fmt.hm(yestSec))
            ])
        }

        if source == .health && preferences.dailyLimit > 0 {
            let target = Double(preferences.dailyLimit) * 60
            VStack(alignment: .leading, spacing: 10) {
                Text(L10n.text("每日时长目标")).font(.headline)
                ProgressView(value: min(todaySec, target), total: target).accessibilityHidden(true)
                Text("\(Fmt.hm(todaySec)) / \(Fmt.hm(target))")
                    .font(.caption.monospacedDigit()).foregroundStyle(ListeningTheme.secondary)
            }
            .listeningPanel()
        }

    }

    @ViewBuilder
    private func usedDevices(on today: String) -> some View {
        let usedToday = devices.filter { ($0.library.dailyTotals[today] ?? 0) > 0 }
        if !usedToday.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                Text(L10n.text("当日设备")).font(.headline)
                ForEach(usedToday) { device in
                    HStack(spacing: 10) {
                        Image(systemName: Fmt.symbol(for: device.displayName))
                            .font(.title3).foregroundStyle(ListeningTheme.accent)
                            .accessibilityHidden(true)
                        Text(preferences.name(for: device))
                        Spacer(minLength: 4)
                        Text(Fmt.hm(device.library.dailyTotals[today] ?? 0))
                            .font(.subheadline.weight(.semibold).monospacedDigit())
                    }
                    .accessibilityElement(children: .combine)
                }
            }
            .listeningPanel()
        }
    }

    private func moodCard(now: Date) -> some View {
        let today = Fmt.dayKey(now)
        let columns = Array(repeating: GridItem(.flexible(), spacing: 6),
                            count: typeSize.isAccessibilitySize ? 2 : 5)
        return VStack(alignment: .leading, spacing: 10) {
            Text(L10n.text("今日心情")).font(.headline)
            LazyVGrid(columns: columns, spacing: 6) {
                ForEach(Array(MoodStore.moods.enumerated()), id: \.offset) { idx, m in
                    let isSelected = mood.entries[today] == idx
                    Button {
                        mood.setMood(idx, forDay: today)
                    } label: {
                        VStack(spacing: 3) {
                            Text(m.emoji).font(.title2)
                            Text(L10n.text(m.label))
                                .font(.caption2)
                                .foregroundStyle(isSelected ? ListeningTheme.accent : ListeningTheme.secondary)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(isSelected ? ListeningTheme.accentFill : ListeningTheme.background)
                        .cornerRadius(10)
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                }
            }
            HStack(spacing: 6) {
                ForEach((0..<7).reversed(), id: \.self) { offset in
                    let d = cal.date(byAdding: .day, value: -offset, to: now)!
                    let key = Fmt.dayKey(d)
                    VStack(spacing: 2) {
                        Text(mood.entries[key].map { MoodStore.moods[$0].emoji } ?? "·")
                            .font(.caption)
                        Text(offset == 0 ? L10n.text("今") : "\(cal.component(.day, from: d))")
                            .font(.caption2).foregroundStyle(ListeningTheme.secondary)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .listeningPanel()
    }

    private func weekCard(_ c: DeviceStats, ending now: Date) -> some View {
        let days: [(label: String, seconds: Double)] = (0..<7).map { i in
            let d = cal.date(byAdding: .day, value: i - 6, to: now)!
            var calendar = cal
            calendar.locale = L10n.locale
            let labels = calendar.shortStandaloneWeekdaySymbols
            return (labels[cal.component(.weekday, from: d) - 1],
                    c.library.dailyTotals[Fmt.dayKey(d)] ?? 0)
        }
        return VStack(alignment: .leading, spacing: 14) {
            Text(L10n.text("近 7 天")).font(.headline)
            ListeningBars(data: days, height: 90)
        }
        .listeningPanel()
    }
}
