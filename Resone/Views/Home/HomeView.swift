import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var appState: AppState
    @StateObject private var viewModel: HomeViewModel

    init(appState: AppState) {
        _viewModel = StateObject(
            wrappedValue: HomeViewModel(
                trackRepository: appState.trackRepository,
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
                        header
                        searchField
                        analyticsPreview
                        trackList
                    }
                    .padding(20)
                }
            }
            .navigationBarHidden(true)
        }
        .task {
            viewModel.load(currentUser: appState.currentUser)
        }
    }

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 8) {
                Text("Resone")
                    .font(.largeTitle.bold())
                    .foregroundStyle(AppTheme.textPrimary)
                Text("曲の中の、好きな瞬間へ。")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.textSecondary)
            }

            Spacer()

            Button {
                Task { await appState.signOut() }
            } label: {
                Image(systemName: "rectangle.portrait.and.arrow.right")
                    .font(.headline)
                    .foregroundStyle(AppTheme.textSecondary)
                    .frame(width: 42, height: 42)
                    .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: 8))
            }
            .accessibilityLabel("ログアウト")
        }
    }

    private var searchField: some View {
        HStack(spacing: 12) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(AppTheme.textSecondary)
            TextField("曲名・アーティストを検索", text: $viewModel.query)
                .textInputAutocapitalization(.never)
                .foregroundStyle(AppTheme.textPrimary)
                .submitLabel(.search)
                .onSubmit { Task { await viewModel.search() } }
            Button {
                Task { await viewModel.search() }
            } label: {
                Image(systemName: "arrow.right.circle.fill")
                    .font(.title3)
                    .foregroundStyle(AppTheme.accentBlue)
            }
            .accessibilityLabel("検索")
        }
        .padding(16)
        .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }

    private var analyticsPreview: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Your resonance")
                .font(.headline)
                .foregroundStyle(AppTheme.textPrimary)

            HStack(spacing: 10) {
                ForEach(viewModel.analytics.sortedRatios.prefix(3), id: \.0) { category, ratio in
                    VStack(alignment: .leading, spacing: 6) {
                        Image(systemName: category.symbolName)
                            .foregroundStyle(category.color)
                        Text(category.rawValue)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(AppTheme.textPrimary)
                        Text("\(Int((ratio * 100).rounded()))%")
                            .font(.title3.bold())
                            .foregroundStyle(category.color)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(12)
                    .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: 8))
                }

                if viewModel.analytics.sortedRatios.prefix(3).isEmpty {
                    Text("投稿すると感性プロフィールが育ちます。")
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.textSecondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
    }

    private var trackList: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(viewModel.query.isEmpty ? "Featured tracks" : "Search results")
                .font(.headline)
                .foregroundStyle(AppTheme.textPrimary)

            ForEach(viewModel.tracks) { track in
                NavigationLink {
                    TrackDetailView(track: track, appState: appState)
                } label: {
                    TrackRowView(track: track)
                }
                .buttonStyle(.plain)
            }
        }
    }
}

#Preview {
    HomeView(appState: AppState())
        .environmentObject(AppState())
}
