import SwiftUI
import GoogleSignIn

@main
struct ResoneApp: App {
    @StateObject private var appState: AppState

    init() {
        FirebaseBootstrap.configureIfNeeded()
        _appState = StateObject(wrappedValue: AppState())
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(appState)
                .onOpenURL { url in
                    GIDSignIn.sharedInstance.handle(url)
                }
        }
    }
}
