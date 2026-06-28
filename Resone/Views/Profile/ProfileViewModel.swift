import Foundation

@MainActor
final class ProfileViewModel: ObservableObject {
    @Published private(set) var analytics = ProfileAnalytics.empty
    @Published private(set) var comments: [TrackComment] = []

    private let commentRepository: CommentRepository
    private let analyticsService: AnalyticsService

    init(commentRepository: CommentRepository, analyticsService: AnalyticsService) {
        self.commentRepository = commentRepository
        self.analyticsService = analyticsService
    }

    func load(user: UserProfile?) {
        guard let user else { return }

        Task {
            do {
                comments = try await commentRepository.fetchUserComments(uid: user.uid)
                analytics = analyticsService.makeProfileAnalytics(comments: comments)
            } catch {
                comments = []
                analytics = .empty
            }
        }
    }
}
