import SwiftUI

@main
struct eatcleanApp: App {
    @StateObject private var appState = AppState()

    var body: some Scene {
        WindowGroup {
            RootContainerView()
                .environmentObject(appState)
                .task {
                    if !appState.isBootstrapped {
                        await appState.bootstrap()
                    }
                }
        }
    }
}
