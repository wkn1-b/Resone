import AuthenticationServices
import SwiftUI

struct AuthView: View {
    @StateObject private var viewModel: AuthViewModel
    @EnvironmentObject private var appState: AppState

    init(appState: AppState) {
        _viewModel = StateObject(wrappedValue: AuthViewModel(appState: appState))
    }

    var body: some View {
        ZStack {
            AppTheme.screenGradient.ignoresSafeArea()

            VStack(alignment: .leading, spacing: 34) {
                Spacer()

                VStack(alignment: .leading, spacing: 14) {
                    Image(systemName: "waveform.path.ecg")
                        .font(.system(size: 48, weight: .semibold))
                        .foregroundStyle(AppTheme.accentPink)

                    Text("Resone")
                        .font(.system(size: 44, weight: .bold))
                        .foregroundStyle(AppTheme.textPrimary)

                    Text("音楽を、ひとりで終わらせない。")
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(AppTheme.textSecondary)
                }

                VStack(spacing: 14) {
                    Button(action: viewModel.signInWithApple) {
                        Label("Appleで続ける", systemImage: "apple.logo")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(AuthButtonStyle(background: .white, foreground: .black))

                    Button(action: viewModel.signInWithGoogle) {
                        Label("Googleで続ける", systemImage: "g.circle.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(AuthButtonStyle(background: AppTheme.surfaceElevated, foreground: .white))

                    if let message = appState.authMessage {
                        Text(message)
                            .font(.footnote)
                            .foregroundStyle(AppTheme.accentOrange)
                    }
                }

                Text(FirebaseServiceNotes.isConfigured ? "Firebase設定を検出しました。" : "Firebase設定未追加のため、デモデータで起動します。")
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary)

                Spacer()
            }
            .padding(28)
            .disabled(viewModel.isSigningIn)
            .opacity(viewModel.isSigningIn ? 0.7 : 1)
        }
    }
}

private struct AuthButtonStyle: ButtonStyle {
    let background: Color
    let foreground: Color

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(foreground)
            .padding(.vertical, 16)
            .padding(.horizontal, 18)
            .background(background, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
    }
}

#Preview {
    AuthView(appState: AppState())
        .environmentObject(AppState())
}
