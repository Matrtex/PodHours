import SwiftUI

@main
struct PodsStatsWatchApp: App {
    @StateObject private var sync = WatchSummarySync.shared
    @StateObject private var appLock = AppLock()

    var body: some Scene {
        WindowGroup {
            AppLockGate(lock: appLock) {
                TimelineView(.everyMinute) { context in
                    WatchListeningView(snapshot: sync.summary, now: context.date, requestStatus: sync.requestStatus,
                                       onRequest: { sync.requestSummary() })
                }
            }
        }
    }
}

private struct WatchListeningView: View {
    let snapshot: ListeningSnapshot?
    let now: Date
    let requestStatus: WatchSummarySync.RequestStatus
    let onRequest: () -> Void

    private var language: String { snapshot?.language ?? L10n.language }
    private var locale: Locale { Locale(identifier: language) }

    private var text: ListeningWidgetCopy {
        ListeningWidgetCopy(language: language)
    }

    var body: some View {
        NavigationStack {
            List {
                if let snapshot {
                    dashboard(snapshot)
                } else {
                    Label(text.refresh, systemImage: "iphone")
                        .font(.footnote)
                }
                syncControls
                if let snapshot, let headphones = snapshot.headphones, !headphones.isEmpty {
                    Section(localized("设备")) {
                        ForEach(headphones) { device in
                            deviceLink(device, snapshot: snapshot)
                        }
                    }
                }
                Section {
                    NavigationLink {
                        HeadphoneChecksView()
                    } label: {
                        Label(localized("耳机工具"), systemImage: "headphones")
                    }
                    NavigationLink {
                        AppLockSettings()
                    } label: {
                        Label(localized("应用锁"), systemImage: "lock.shield")
                    }
                }
            }
            .lineLimit(nil)
            .navigationTitle("PodsStats")
        }
        .environment(\.locale, locale)
        .environment(\.layoutDirection, L10n.isRightToLeft(language) ? .rightToLeft : .leftToRight)
    }

    @ViewBuilder
    private func dashboard(_ snapshot: ListeningSnapshot) -> some View {
        let today = snapshot.includesToday(now)
        VStack(alignment: .leading, spacing: 8) {
            summary(text.today, today ? snapshot.todaySeconds : nil)
            if today, let goal = snapshot.dailyGoalMinutes, goal > 0 {
                let target = Double(goal) * 60
                ProgressView(value: min(snapshot.todaySeconds, target), total: target) {
                    Text(localized("每日时长目标")).font(.caption2)
                } currentValueLabel: {
                    Text(duration(target))
                }
                .tint(.teal)
            }
        }
        .privacySensitive()
        weekSummary(snapshot.dailySeconds, snapshot: snapshot)
        if let updatedAt = snapshot.updatedAt {
            let date = updatedAt.formatted(.dateTime.year().month(.abbreviated).day().hour().minute().locale(locale))
            Label(formatted("更新于 %@", date), systemImage: "clock")
                .font(.caption2)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func deviceLink(_ device: ListeningSnapshot.Headphone, snapshot: ListeningSnapshot) -> some View {
        NavigationLink {
            List {
                summary(text.today, snapshot.includesToday(now) ? device.todaySeconds : nil)
                    .privacySensitive()
                weekSummary(device.dailySeconds ?? [], snapshot: snapshot)
                summary(text.total, device.totalSeconds)
                    .privacySensitive()
            }
            .navigationTitle(device.name)
        } label: {
            Label(device.name, systemImage: device.iconName ?? "headphones")
                .fixedSize(horizontal: false, vertical: true)
                .multilineTextAlignment(.leading)
        }
    }

    @ViewBuilder
    private func weekSummary(_ days: [Double], snapshot: ListeningSnapshot) -> some View {
        if !days.isEmpty {
            VStack(alignment: .leading, spacing: 3) {
                summary(text.week, days.reduce(0, +))
                if !snapshot.includesToday(now) {
                    let date = snapshot.day.formatted(.dateTime.year().month(.abbreviated).day().locale(locale))
                    Text(formatted("截至 %@", date)).font(.caption2).foregroundStyle(.secondary)
                }
            }
            .privacySensitive()
        }
    }

    @ViewBuilder
    private var syncControls: some View {
        Button(action: onRequest) {
            Label(localized(requestStatus == .syncing ? "正在同步…" : "立即同步"),
                  systemImage: "arrow.triangle.2.circlepath")
        }
        .disabled(requestStatus == .syncing)
        switch requestStatus {
        case .synced: status("已同步", symbol: "checkmark.circle")
        case .unavailable: status("无法连接 iPhone", symbol: "iphone.slash")
        case .failed: status("同步失败，请在 iPhone 上打开 PodsStats 后重试。", symbol: "exclamationmark.circle")
        case .idle, .syncing: EmptyView()
        }
    }

    private func status(_ key: String, symbol: String) -> some View {
        Label(localized(key), systemImage: symbol)
            .font(.caption2)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func summary(_ title: String, _ seconds: Double?) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title).font(.caption).foregroundStyle(.secondary)
            Text(seconds.map(duration) ?? "—").font(.headline.monospacedDigit()).minimumScaleFactor(0.65)
        }
    }

    private func duration(_ seconds: Double) -> String {
        let formatter = DateComponentsFormatter()
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = locale
        formatter.calendar = calendar
        formatter.allowedUnits = seconds < 60 ? [.second] : [.hour, .minute]
        formatter.unitsStyle = .abbreviated
        return formatter.string(from: seconds) ?? "—"
    }

    private func localized(_ key: String) -> String { L10n.text(key, language: language) }

    private func formatted(_ key: String, _ value: String) -> String {
        String(format: localized(key), locale: locale, value)
    }
}
