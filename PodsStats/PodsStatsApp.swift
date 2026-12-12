import SwiftUI

@main
struct PodsStatsApp: App {
    @StateObject private var preferences = Preferences()
    @StateObject private var releaseHistory = AppReleaseHistory()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(preferences)
                .environmentObject(releaseHistory)
                .environment(\.locale, Locale(identifier: preferences.language))
                .environment(\.layoutDirection, L10n.isRightToLeft(preferences.language) ? .rightToLeft : .leftToRight)
                .preferredColorScheme(preferences.theme.scheme)
                .task(id: scenePhase) {
                    if scenePhase == .active { await releaseHistory.refresh() }
                }
        }
        .commands { ListeningNavigationCommands() }
    }
}
