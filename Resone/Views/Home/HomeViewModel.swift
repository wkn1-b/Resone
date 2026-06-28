import Foundation

@MainActor
final class HomeViewModel: ObservableObject {
    @Published var query = ""
    @Published private(set) var tracks: [Track] = []
    @Published private(set) var analytics = ProfileAnalytics.empty
    @Published var errorMessage: String?

    private let trackRepository: TrackRepository
    private let commentRepository: CommentRepository
    private let analyticsService: AnalyticsService

    init(trackRepository: TrackRepository, commentRepository: CommentRepository, analyticsService: AnalyticsService) {
        self.trackRepository = trackRepository
        self.commentRepository = commentRepository
        self.analyticsService = analyticsService
    }

    func load(currentUser: UserProfile?) {
        Task {
            await search()
            await refreshAnalytics(currentUser: currentUser)
        }
    }

    func search() async {
        do {
            tracks = try await trackRepository.searchTracks(query: query)
            errorMessage = nil
        } catch {
            errorMessage = "曲検索に失敗しました。"
        }
    }

    func refreshAnalytics(currentUser: UserProfile?) async {
        guard let currentUser else {
            analytics = .empty
            return
        }

        do {
            let comments = try await commentRepository.fetchUserComments(uid: currentUser.uid)
            analytics = analyticsService.makeProfileAnalytics(comments: comments)
        } catch {
            analytics = .empty
        }
    }
}
