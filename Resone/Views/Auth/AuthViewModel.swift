import Foundation

@MainActor
final class AuthViewModel: ObservableObject {
    @Published var isSigningIn = false

    private let appState: AppState

    init(appState: AppState) {
        self.appState = appState
    }

    func signInWithApple() {
        Task {
            isSigningIn = true
            await appState.signInWithApple()
            isSigningIn = false
        }
    }

    func signInWithGoogle() {
        Task {
            isSigningIn = true
            await appState.signInWithGoogle()
            isSigningIn = false
        }
    }
}
