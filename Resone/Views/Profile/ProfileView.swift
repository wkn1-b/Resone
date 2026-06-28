import SwiftUI

struct ProfileView: View {
    @EnvironmentObject private var appState: AppState
    @StateObject private var viewModel: ProfileViewModel

    init(appState: AppState) {
        _viewModel = StateObject(
            wrappedValue: ProfileViewModel(
                commentRepository: appState.commentRepository,
                analyticsService: appState.analyticsService
            )
        )
    }

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.screenGradient.ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: 22) {
                        profileHeader
                        resonanceBars
                        recentPosts
                    }
                    .padding(20)
                }
            }
            .navigationTitle("感性プロフィール")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
        }
        .task {
            viewModel.load(user: appState.currentUser)
        }
    }

    private var profileHeader: some View {
        HStack(spacing: 14) {
            Image(systemName: appState.currentUser?.icon ?? "person.crop.circle.fill")
                .font(.system(size: 44))
                .foregroundStyle(AppTheme.accentPurple)
                .frame(width: 68, height: 68)
                .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: 8))

            VStack(alignment: .leading, spacing: 6) {
                Text(appState.currentUser?.name ?? "Guest")
                    .font(.title2.bold())
                    .foregroundStyle(AppTheme.textPrimary)
                Text("\(viewModel.comments.count)件の考察")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.textSecondary)
            }
        }
    }

    private var resonanceBars: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Music resonance")
                .font(.headline)
                .foregroundStyle(AppTheme.textPrimary)

            ForEach(CommentCategory.allCases) { category in
                let ratio = viewModel.analytics.ratios[category, default: 0]
                VStack(alignment: .leading, spacing: 7) {
                    HStack {
                        Label(category.rawValue, systemImage: category.symbolName)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(AppTheme.textPrimary)
                        Spacer()
                        Text("\(Int((ratio * 100).rounded()))%")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(category.color)
                    }

                    GeometryReader { proxy in
                        ZStack(alignment: .leading) {
                            RoundedRectangle(cornerRadius: 4)
                                .fill(AppTheme.surfaceElevated)
                            RoundedRectangle(cornerRadius: 4)
                                .fill(category.color)
                                .frame(width: max(6, proxy.size.width * ratio))
                        }
                    }
                    .frame(height: 8)
                }
            }
        }
        .padding(16)
        .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: 8))
    }

    private var recentPosts: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("最近の投稿")
                .font(.headline)
                .foregroundStyle(AppTheme.textPrimary)

            if viewModel.comments.isEmpty {
                Text("曲ページで考察を投稿すると、ここに履歴が表示されます。")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.textSecondary)
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: 8))
            } else {
                ForEach(viewModel.comments.prefix(6)) { comment in
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text(comment.timestamp.minuteSecondText)
                                .font(.caption.weight(.bold))
                                .foregroundStyle(comment.category.color)
                            Text(comment.category.rawValue)
                                .font(.caption)
                                .foregroundStyle(AppTheme.textSecondary)
                        }
                        Text(comment.text)
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.textPrimary)
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: 8))
                }
            }
        }
    }
}

#Preview {
    ProfileView(appState: AppState())
        .environmentObject(AppState())
}
