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
    let onRefresh: () async -> Void
    @StateObject private var mood = MoodStore()
    @Environment(\.dynamicTypeSize) private var typeSize

    private var cal: Calendar { Calendar(identifier: .gregorian) }

    var body: some View {
        let now = Date()
        ListeningPage(onRefresh: onRefresh) {
            ListeningHeading(title: "今天", subtitle: Fmt.date(now))
            if let errorText {
                ListeningEmptyState(title: "健康数据读取失败", symbol: "exclamationmark.triangle",
                                    detail: errorText)
            }
            if !hasLoaded {
                ProgressView("正在读取健康数据…")
                    .tint(ListeningTheme.accent)
                    .listeningPanel()
            } else if let combined {
                content(combined, now: now)
            } else if errorText == nil {
                ListeningEmptyState(title: "暂无耳机聆听记录",
                                    detail: "请在「设置 → 隐私与安全性 → 健康 → PodsStats」检查「耳机音频暴露」权限。")
            }
            moodCard(now: now)
            if let lastUpdated {
                Label("更新于 \(Fmt.updatedFmt.string(from: lastUpdated))", systemImage: "clock")
                    .font(.caption)
                    .foregroundStyle(ListeningTheme.secondary)
            }
        }
    }

    @ViewBuilder
    private func content(_ c: DeviceStats, now: Date) -> some View {
        let today = Fmt.dayKey(now)
        let yesterdayDate = cal.date(byAdding: .day, value: -1, to: now)!
        let yesterday = Fmt.dayKey(yesterdayDate)
        let todaySec = c.library.dailyTotals[today] ?? 0
        let yestSec = c.library.dailyTotals[yesterday] ?? 0
        let todaySessions = c.library.dailySessions[today] ?? []
        let diff = todaySec - yestSec
        let comparison = diff == 0 ? nil : (diff > 0 ? "比昨天多 \(Fmt.hm(diff))" : "比昨天少 \(Fmt.hm(-diff))")
        let volume = c.library.avgDb(onDay: today).map { String(format: "%.1f dB", $0) } ?? "—"

        DurationPanel(title: "今日聆听", seconds: todaySec, symbol: "headphones", detail: comparison)
        ListeningMetrics(values: [
            ("今日次数", "\(todaySessions.count) 次"),
            ("今日均量", volume),
            ("昨日总计", Fmt.hm(yestSec))
        ])
        .listeningPanel()

        weekCard(c, ending: now)

        let usedToday = devices.filter { ($0.library.dailyTotals[today] ?? 0) > 0 }
        if !usedToday.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                Text("今日设备").font(.headline)
                ForEach(Array(usedToday.enumerated()), id: \.offset) { _, device in
                    HStack(spacing: 10) {
                        Image(systemName: Fmt.symbol(for: device.displayName))
                            .font(.title3).foregroundStyle(ListeningTheme.accent)
                            .accessibilityHidden(true)
                        Text(device.displayName)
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
            Text("今日心情").font(.headline)
            LazyVGrid(columns: columns, spacing: 6) {
                ForEach(Array(MoodStore.moods.enumerated()), id: \.offset) { idx, m in
                    let isSelected = mood.entries[today] == idx
                    Button {
                        mood.setMood(idx, forDay: today)
                    } label: {
                        VStack(spacing: 3) {
                            Text(m.emoji).font(.title2)
                            Text(m.label)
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
                        Text(offset == 0 ? "今" : "\(cal.component(.day, from: d))")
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
            let labels = ["日", "一", "二", "三", "四", "五", "六"]
            return (labels[cal.component(.weekday, from: d) - 1],
                    c.library.dailyTotals[Fmt.dayKey(d)] ?? 0)
        }
        return VStack(alignment: .leading, spacing: 14) {
            Text("近 7 天").font(.headline)
            ListeningBars(data: days, height: 90)
        }
        .listeningPanel()
    }
}
