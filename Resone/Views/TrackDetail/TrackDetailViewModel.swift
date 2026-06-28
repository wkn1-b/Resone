import Foundation

@MainActor
final class TrackDetailViewModel: ObservableObject {
    @Published private(set) var comments: [TrackComment] = []
    @Published var selectedTimestamp: Double
    @Published var selectedCategory: CommentCategory = .emotion
    @Published var commentText = ""
    @Published var memoText = ""
    @Published var replyDrafts: [String: String] = [:]
    @Published var errorMessage: String?

    let track: Track

    private let commentRepository: CommentRepository
    private let memoRepository: MemoRepository
    private let analyticsService: AnalyticsService

    init(track: Track, commentRepository: CommentRepository, memoRepository: MemoRepository, analyticsService: AnalyticsService) {
        self.track = track
        self.commentRepository = commentRepository
        self.memoRepository = memoRepository
        self.analyticsService = analyticsService
        self.selectedTimestamp = min(30, track.duration)
    }

    var heatmap: [HeatmapSegment] {
        analyticsService.makeHeatmap(track: track, comments: comments)
    }

    var visibleComments: [TrackComment] {
        comments.sorted { first, second in
            abs(first.timestamp - selectedTimestamp) < abs(second.timestamp - selectedTimestamp)
        }
    }

    func load(user: UserProfile?) {
        Task {
            await refreshComments()
            await loadMemo(user: user)
        }
    }

    func refreshComments() async {
        do {
            comments = try await commentRepository.fetchComments(trackId: track.trackId)
            errorMessage = nil
        } catch {
            errorMessage = "コメントの取得に失敗しました。"
        }
    }

    func select(segment: HeatmapSegment) {
        selectedTimestamp = segment.start
    }

    func postComment(user: UserProfile?) {
        guard let user else { return }
        let text = commentText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard text.isEmpty == false else { return }

        Task {
            do {
                _ = try await commentRepository.createComment(
                    trackId: track.trackId,
                    user: user,
                    timestamp: selectedTimestamp,
                    category: selectedCategory,
                    text: text
                )
                commentText = ""
                await refreshComments()
            } catch {
                errorMessage = "コメントの投稿に失敗しました。"
            }
        }
    }

    func toggleLike(comment: TrackComment, user: UserProfile?) {
        guard let user else { return }
        Task {
            do {
                try await commentRepository.toggleLike(commentId: comment.commentId, uid: user.uid)
                await refreshComments()
            } catch {
                errorMessage = "共感の更新に失敗しました。"
            }
        }
    }

    func postReply(comment: TrackComment, user: UserProfile?) {
        guard let user else { return }
        let text = replyDrafts[comment.commentId, default: ""].trimmingCharacters(in: .whitespacesAndNewlines)
        guard text.isEmpty == false else { return }

        Task {
            do {
                _ = try await commentRepository.createReply(commentId: comment.commentId, user: user, text: text)
                replyDrafts[comment.commentId] = ""
                await refreshComments()
            } catch {
                errorMessage = "返信の投稿に失敗しました。"
            }
        }
    }

    func loadMemo(user: UserProfile?) async {
        guard let user else { return }
        do {
            memoText = try await memoRepository.fetchMemo(uid: user.uid, trackId: track.trackId, timestamp: selectedTimestamp)?.memo ?? ""
        } catch {
            memoText = ""
        }
    }

    func saveMemo(user: UserProfile?) {
        guard let user else { return }
        Task {
            do {
                _ = try await memoRepository.saveMemo(uid: user.uid, trackId: track.trackId, timestamp: selectedTimestamp, memo: memoText)
            } catch {
                errorMessage = "メモの保存に失敗しました。"
            }
        }
    }
}
