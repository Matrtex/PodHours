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

    private var language: String { snapshot?.language ?? L10n.language }

    private var text: ListeningWidgetCopy {
        ListeningWidgetCopy(language: language)
    }

    var body: some View {
        NavigationStack {
            List {
                if let snapshot {
                    let calendar = Calendar.current
                    let snapshotDay = calendar.startOfDay(for: snapshot.day)
                    let today = calendar.startOfDay(for: now)
                    let offset = max(0, calendar.dateComponents([.day], from: snapshotDay, to: today).day ?? 0)
                    summary(text.today, offset == 0 ? snapshot.todaySeconds : 0)
                    if !snapshot.dailySeconds.isEmpty {
                        summary(text.week, recentTotal(snapshot.dailySeconds, offset: offset))
                    }
                    ForEach(snapshot.headphones ?? []) { device in
                        NavigationLink {
                            List {
                                summary(text.today, offset == 0 ? device.todaySeconds : 0)
                                if let days = device.dailySeconds {
                                    summary(text.week, recentTotal(days, offset: offset))
                                }
                                summary(text.total, device.totalSeconds)
                            }
                            .navigationTitle(device.name)
                        } label: {
                            Label(device.name, systemImage: device.iconName ?? "headphones")
                        }
                    }
                } else {
                    Label(text.refresh, systemImage: "iphone")
                        .font(.footnote)
                }
            }
            .navigationTitle("PodsStats")
        }
        .environment(\.locale, Locale(identifier: language))
        .environment(\.layoutDirection, L10n.isRightToLeft(language) ? .rightToLeft : .leftToRight)
    }

    private func recentTotal(_ days: [Double], offset: Int) -> Double {
        // 用自然日滚动窗口，越过午夜时移除已超出最近七天的记录。
        days.dropFirst(min(offset, days.count)).reduce(0, +)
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
