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

    private var text: ListeningWidgetCopy {
        ListeningWidgetCopy(language: snapshot?.language ?? Locale.current.language.languageCode?.identifier ?? "en")
    }

    var body: some View {
        NavigationStack {
            List {
                if let snapshot {
                    let calendar = Calendar.current
                    let day = calendar.startOfDay(for: now)
                    let offset = max(0, calendar.dateComponents([.day], from: snapshot.day, to: day).day ?? 0)
                    summary(text.today, offset == 0 ? snapshot.todaySeconds : 0)
                    summary(text.week, snapshot.dailySeconds.dropFirst(min(offset, 7)).reduce(0, +))
                    ForEach(snapshot.headphones ?? []) { device in
                        NavigationLink {
                            List {
                                summary(text.today, offset == 0 ? device.todaySeconds : 0)
                                summary(text.total, device.totalSeconds)
                            }
                            .navigationTitle(device.name)
                        } label: {
                            Label(device.name, systemImage: "headphones")
                        }
                    }
                } else {
                    Label(text.refresh, systemImage: "iphone")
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
