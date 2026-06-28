import SwiftUI
import UIKit

struct TrackDetailView: View {
    @EnvironmentObject private var appState: AppState
    @StateObject private var viewModel: TrackDetailViewModel

    init(track: Track, appState: AppState) {
        _viewModel = StateObject(
            wrappedValue: TrackDetailViewModel(
                track: track,
                commentRepository: appState.commentRepository,
                memoRepository: appState.memoRepository,
                analyticsService: appState.analyticsService
            )
        )
    }

    var body: some View {
        ZStack {
            AppTheme.screenGradient.ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    trackHeader
                    HeatmapView(segments: viewModel.heatmap, onSelect: viewModel.select(segment:))
                    timestampPicker
                    categoryPicker
                    commentComposer
                    memoEditor
                    externalLinks
                    commentsSection
                }
                .padding(20)
            }
        }
        .navigationTitle(viewModel.track.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .task {
            viewModel.load(user: appState.currentUser)
        }
        .onChange(of: viewModel.selectedTimestamp) { _, _ in
            Task { await viewModel.loadMemo(user: appState.currentUser) }
        }
    }

    private var trackHeader: some View {
        HStack(alignment: .center, spacing: 18) {
            ZStack {
                RoundedRectangle(cornerRadius: 8)
                    .fill(
                        LinearGradient(
                            colors: [AppTheme.accentPurple, AppTheme.accentBlue, AppTheme.accentPink],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .shadow(color: AppTheme.accentPurple.opacity(0.35), radius: 18, y: 10)

                Image(systemName: viewModel.track.artwork)
                    .font(.system(size: 44, weight: .semibold))
                    .foregroundStyle(.white)
                    .symbolEffect(.pulse)
            }
            .frame(width: 108, height: 108)

            VStack(alignment: .leading, spacing: 8) {
                Text(viewModel.track.title)
                    .font(.title2.bold())
                    .foregroundStyle(AppTheme.textPrimary)
                Text(viewModel.track.artist)
                    .font(.headline)
                    .foregroundStyle(AppTheme.textSecondary)
                Text("\(viewModel.track.album) ・ \(viewModel.track.duration.minuteSecondText)")
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary)
            }
        }
    }

    private var timestampPicker: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("瞬間を選ぶ", systemImage: "timer")
                    .font(.headline)
                    .foregroundStyle(AppTheme.textPrimary)
                Spacer()
                Text(viewModel.selectedTimestamp.minuteSecondText)
                    .font(.title3.bold())
                    .foregroundStyle(AppTheme.accentOrange)
            }

            Slider(value: $viewModel.selectedTimestamp, in: 0...viewModel.track.duration, step: 1)
                .tint(AppTheme.accentOrange)

            TextField("01:23", value: $viewModel.selectedTimestamp, formatter: secondsFormatter)
                .keyboardType(.numberPad)
                .foregroundStyle(AppTheme.textPrimary)
                .padding(12)
                .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: 8))
        }
        .padding(16)
        .background(AppTheme.surface.opacity(0.72), in: RoundedRectangle(cornerRadius: 8))
    }

    private var categoryPicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(CommentCategory.allCases) { category in
                    Button {
                        viewModel.selectedCategory = category
                    } label: {
                        Label(category.rawValue, systemImage: category.symbolName)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(viewModel.selectedCategory == category ? .white : category.color)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 10)
                            .background(
                                (viewModel.selectedCategory == category ? category.color : AppTheme.surface),
                                in: RoundedRectangle(cornerRadius: 8)
                            )
                    }
                }
            }
        }
    }

    private var commentComposer: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("考察を書く")
                .font(.headline)
                .foregroundStyle(AppTheme.textPrimary)

            TextEditor(text: $viewModel.commentText)
                .frame(minHeight: 92)
                .scrollContentBackground(.hidden)
                .foregroundStyle(AppTheme.textPrimary)
                .padding(10)
                .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: 8))

            Button {
                viewModel.postComment(user: appState.currentUser)
            } label: {
                Label("投稿する", systemImage: "paperplane.fill")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(PrimaryButtonStyle(color: viewModel.selectedCategory.color))
        }
    }

    private var memoEditor: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("非公開メモ", systemImage: "lock.fill")
                .font(.headline)
                .foregroundStyle(AppTheme.textPrimary)

            TextField("自分だけの気づきを残す", text: $viewModel.memoText, axis: .vertical)
                .lineLimit(2...5)
                .foregroundStyle(AppTheme.textPrimary)
                .padding(12)
                .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: 8))

            Button {
                viewModel.saveMemo(user: appState.currentUser)
            } label: {
                Label("メモを保存", systemImage: "tray.and.arrow.down.fill")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(SecondaryButtonStyle())
        }
    }

    private var externalLinks: some View {
        HStack(spacing: 10) {
            LinkButton(title: "Spotify", symbol: "music.note", url: viewModel.track.spotifyURL)
            LinkButton(title: "Apple", symbol: "apple.logo", url: viewModel.track.appleMusicURL)
            LinkButton(title: "YouTube", symbol: "play.rectangle.fill", url: viewModel.track.youtubeMusicURL)
        }
    }

    private var commentsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("近い瞬間の考察")
                .font(.headline)
                .foregroundStyle(AppTheme.textPrimary)

            ForEach(viewModel.visibleComments) { comment in
                CommentCardView(
                    comment: comment,
                    currentUserID: appState.currentUser?.uid,
                    replyText: Binding(
                        get: { viewModel.replyDrafts[comment.commentId, default: ""] },
                        set: { viewModel.replyDrafts[comment.commentId] = $0 }
                    ),
                    onLike: { viewModel.toggleLike(comment: comment, user: appState.currentUser) },
                    onReply: { viewModel.postReply(comment: comment, user: appState.currentUser) }
                )
            }
        }
    }

    private var secondsFormatter: NumberFormatter {
        let formatter = NumberFormatter()
        formatter.numberStyle = .none
        formatter.minimum = 0
        formatter.maximum = NSNumber(value: viewModel.track.duration)
        return formatter
    }
}

private struct PrimaryButtonStyle: ButtonStyle {
    let color: Color

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(.white)
            .padding(.vertical, 14)
            .background(color, in: RoundedRectangle(cornerRadius: 8))
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
    }
}

private struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(AppTheme.textPrimary)
            .padding(.vertical, 14)
            .background(AppTheme.surfaceElevated, in: RoundedRectangle(cornerRadius: 8))
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
    }
}

private struct LinkButton: View {
    let title: String
    let symbol: String
    let url: URL?

    var body: some View {
        Button {
            guard let url else { return }
            UIApplication.shared.open(url)
        } label: {
            Label(title, systemImage: symbol)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(AppTheme.surfaceElevated, in: RoundedRectangle(cornerRadius: 8))
        }
        .disabled(url == nil)
    }
}
