import SwiftUI

@main
struct PodsStatsWatchApp: App {
    @StateObject private var sync = WatchSummarySync.shared

    var body: some Scene {
        WindowGroup {
            TimelineView(.everyMinute) { context in
                WatchListeningView(snapshot: sync.summary, now: context.date)
            }
        }
    }
}

private struct WatchListeningView: View {
    let snapshot: ListeningSnapshot?
    let now: Date

    private var chinese: Bool { (snapshot?.language ?? Locale.current.identifier).hasPrefix("zh") }

    var body: some View {
        NavigationStack {
            List {
                if let snapshot {
                    let calendar = Calendar.current
                    let day = calendar.startOfDay(for: now)
                    let offset = max(0, calendar.dateComponents([.day], from: snapshot.day, to: day).day ?? 0)
                    summary(chinese ? "今日" : "Today", offset == 0 ? snapshot.todaySeconds : 0)
                    summary(chinese ? "近 7 天" : "Last 7 days", snapshot.dailySeconds.dropFirst(min(offset, 7)).reduce(0, +))
                    ForEach(snapshot.headphones ?? []) { device in
                        NavigationLink {
                            List {
                                summary(chinese ? "今日" : "Today", offset == 0 ? device.todaySeconds : 0)
                                summary(chinese ? "累计" : "Total", device.totalSeconds)
                            }
                            .navigationTitle(device.name)
                        } label: {
                            Label(device.name, systemImage: "headphones")
                        }
                    }
                } else {
                    Label(chinese ? "请先在 iPhone 刷新记录" : "Refresh PodsStats on your iPhone", systemImage: "iphone")
                        .font(.footnote)
                }
            }
            .navigationTitle("PodsStats")
        }
    }

    private func summary(_ title: String, _ seconds: Double) -> some View {
        let minutes = Int(seconds / 60)
        return VStack(alignment: .leading, spacing: 3) {
            Text(title).font(.caption).foregroundStyle(.secondary)
            Text(minutes >= 60 ? "\(minutes / 60)h \(minutes % 60)m" : "\(minutes)m")
                .font(.headline.monospacedDigit()).minimumScaleFactor(0.65)
        }
    }
}
