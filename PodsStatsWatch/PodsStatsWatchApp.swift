import SwiftUI

@main
struct PodsStatsWatchApp: App {
    @StateObject private var sync = WatchSummarySync.shared
    @StateObject private var appLock = AppLock()
    @StateObject private var releaseHistory = AppReleaseHistory()

    var body: some Scene {
        WindowGroup {
            AppLockGate(lock: appLock) {
                TimelineView(.everyMinute) { context in
                    WatchListeningView(snapshot: sync.summary, now: context.date, requestStatus: sync.requestStatus,
                                       onRequest: { sync.requestSummary() }, releaseHistory: releaseHistory)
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
    @ObservedObject var releaseHistory: AppReleaseHistory
    @AppStorage("watch.themeMode") private var watchThemeMode = "follow"

    private var language: String { snapshot?.language ?? L10n.language }
    private var locale: Locale { Locale(identifier: language) }
    private var isChristmas: Bool {
        watchThemeMode == "christmas" || (watchThemeMode == "follow" && snapshot?.themeRaw == "christmas")
    }
    private var primaryTint: Color {
        isChristmas ? Color(red: 0.94, green: 0.30, blue: 0.34) : .teal
    }
    private var highlightTint: Color {
        isChristmas ? Color(red: 0.97, green: 0.79, blue: 0.43) : .teal
    }

    private var text: ListeningWidgetCopy {
        ListeningWidgetCopy(language: language)
    }

    var body: some View {
        NavigationStack {
            List {
                if isChristmas {
                    Label(localized("圣诞夜"), systemImage: "sparkles")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(highlightTint)
                }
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
                    Button {
                        watchThemeMode = isChristmas ? "default" : "christmas"
                    } label: {
                        Label(
                            localized(isChristmas ? "圣诞夜" : "主题"),
                            systemImage: isChristmas ? "snowflake" : "paintpalette"
                        )
                        .foregroundStyle(isChristmas ? highlightTint : .primary)
                    }
                    .accessibilityLabel(localized("主题"))
                    .accessibilityValue(localized(isChristmas ? "圣诞夜" : "跟随系统"))
                    .accessibilityAddTraits(isChristmas ? .isSelected : [])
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
                    NavigationLink {
                        WatchReleaseHistoryView(language: language, history: releaseHistory)
                    } label: {
                        Label(localized("更新日志"), systemImage: "clock.arrow.circlepath")
                    }
                }
            }
            .lineLimit(nil)
            .navigationTitle("PodsStats")
            .scrollContentBackground(isChristmas ? .hidden : .visible)
            .background {
                if isChristmas {
                    LinearGradient(
                        colors: [Color(red: 0.05, green: 0.13, blue: 0.09), Color(red: 0.13, green: 0.05, blue: 0.07)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    .ignoresSafeArea()
                }
            }
        }
        .tint(primaryTint)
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
                .tint(highlightTint)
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
        .accessibilityElement(children: .combine)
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

private struct WatchReleaseHistoryView: View {
    let language: String
    @ObservedObject var history: AppReleaseHistory

    private func t(_ key: String) -> String { L10n.text(key, language: language) }

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 3) {
                    Text(t("当前安装版本"))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    Text("PodsStats v\(history.installedVersion)")
                        .font(.headline.monospacedDigit())
                }
                if let available = history.available {
                    Text(String(format: t("新版本 %@ 可用"), locale: Locale(identifier: language), available.version))
                        .font(.caption2)
                        .foregroundStyle(.teal)
                }
                Button {
                    Task { await history.refresh(force: true) }
                } label: {
                    Label(t(history.loading ? "正在检查…" : "检查更新"), systemImage: "arrow.clockwise")
                }
                .disabled(history.loading)
            }

            ForEach(history.mergedEntries(language: language)) { entry in
                Section {
                    Text(entry.title)
                        .font(.caption.weight(.semibold))
                    ForEach(Array(entry.bullets.enumerated()), id: \.offset) { _, bullet in
                        Text("• \(bullet)")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                } header: {
                    HStack(spacing: 6) {
                        Text("v\(entry.version)")
                        if entry.isCurrent {
                            Text(t("当前版本"))
                                .foregroundStyle(.teal)
                        }
                    }
                }
            }
        }
        .lineLimit(nil)
        .navigationTitle(t("更新日志"))
        .task { await history.refresh() }
    }
}
