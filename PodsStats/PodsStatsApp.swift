import SwiftUI

@main
struct PodsStatsApp: App {
    @StateObject private var preferences = Preferences()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(preferences)
                .environment(\.locale, Locale(identifier: preferences.language))
                .preferredColorScheme(preferences.theme.scheme)
        }
    }
}
