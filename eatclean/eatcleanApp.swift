import SwiftUI

@main
struct eatcleanApp: App {
    @StateObject private var appState = AppState()
    @StateObject private var themeManager = ThemeManager.shared

    var body: some Scene {
        WindowGroup {
            RootContainerView()
                .environmentObject(appState)
                .environmentObject(themeManager)
                .preferredColorScheme(themeManager.preferredColorScheme)
                .task {
                    if !appState.isBootstrapped {
                        await appState.bootstrap()
                    }
                }
        }
    }
}
