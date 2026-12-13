import Combine
import SwiftUI

@main
struct PodsStatsApp: App {
    @UIApplicationDelegateAdaptor(ListeningReminderDelegate.self) private var reminderDelegate
    @StateObject private var preferences = Preferences()
    @StateObject private var releaseHistory = AppReleaseHistory()
    @StateObject private var automaticBackup = AutomaticSettingsBackup()
    @StateObject private var appLock = AppLock()
    @Environment(\.scenePhase) private var scenePhase

    init() {
        WinterPreferences.migrateIfNeeded()
    }

    var body: some Scene {
        WindowGroup {
            AppLockGate(lock: appLock) { ContentView() }
                .environmentObject(preferences)
                .environmentObject(releaseHistory)
                .environmentObject(automaticBackup)
                .environment(\.locale, Locale(identifier: preferences.language))
                .environment(\.layoutDirection, L10n.isRightToLeft(preferences.language) ? .rightToLeft : .leftToRight)
                .preferredColorScheme(preferences.theme.resolvedEffective.scheme ?? preferences.appearanceMode.resolvedScheme)
                .task(id: scenePhase) {
                    if scenePhase == .active {
                        DisplayFrameRateController.shared.apply(
                            enabled: preferences.highRefreshRateEnabled,
                            selection: preferences.preferredRefreshRate,
                            recordLog: false
                        )
                        automaticBackup.update(preferences: preferences, retry: true)
                        await releaseHistory.refresh()
                    } else if scenePhase == .background {
                        DisplayFrameRateController.shared.suspendForBackground()
                    }
                }
                .onReceive(UserDefaults.standardChangePublisher) { _ in
                    if scenePhase == .active { automaticBackup.update(preferences: preferences) }
                }
        }
        .commands { ListeningNavigationCommands() }
    }
}

private extension UserDefaults {
    static let standardChangePublisher = NotificationCenter.default
        .publisher(for: didChangeNotification, object: standard)
        .debounce(for: .seconds(1), scheduler: RunLoop.main)
}
