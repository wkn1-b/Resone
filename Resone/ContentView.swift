import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var appState: AppState

    var body: some View {
        Group {
            if appState.currentUser == nil {
                AuthView(appState: appState)
            } else {
                MainTabView(appState: appState)
            }
        }
        .tint(AppTheme.accentPurple)
    }
}

private struct MainTabView: View {
    let appState: AppState

    var body: some View {
        TabView {
            HomeView(appState: appState)
                .tabItem {
                    Label("探す", systemImage: "magnifyingglass")
                }

            ProfileView(appState: appState)
                .tabItem {
                    Label("プロフィール", systemImage: "person.crop.circle")
                }
        }
    }
}

#Preview {
    ContentView()
        .environmentObject(AppState())
}
