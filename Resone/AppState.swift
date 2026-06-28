import Foundation

final class AppState: ObservableObject {
    @Published private(set) var currentUser: UserProfile?
    @Published var authMessage: String?

    let authService: AuthService
    let trackRepository: TrackRepository
    let commentRepository: CommentRepository
    let memoRepository: MemoRepository
    let analyticsService: AnalyticsService

    init() {
        FirebaseBootstrap.configureIfNeeded()

        let usesFirebase = FirebaseServiceNotes.isConfigured
        let authService: AuthService = usesFirebase ? FirebaseAuthService() : MockAuthService()
        self.authService = authService
        self.trackRepository = usesFirebase ? FirestoreTrackRepository() as TrackRepository : InMemoryTrackRepository() as TrackRepository
        self.commentRepository = usesFirebase ? FirestoreCommentRepository() as CommentRepository : InMemoryCommentRepository() as CommentRepository
        self.memoRepository = usesFirebase ? FirestoreMemoRepository() as MemoRepository : InMemoryMemoRepository() as MemoRepository
        self.analyticsService = AnalyticsService()
        self.currentUser = authService.currentUser
    }

    init(
        authService: AuthService,
        trackRepository: TrackRepository,
        commentRepository: CommentRepository,
        memoRepository: MemoRepository,
        analyticsService: AnalyticsService
    ) {
        self.authService = authService
        self.trackRepository = trackRepository
        self.commentRepository = commentRepository
        self.memoRepository = memoRepository
        self.analyticsService = analyticsService
        self.currentUser = authService.currentUser
    }

    @MainActor
    func signInWithApple() async {
        do {
            currentUser = try await authService.signInWithApple()
            authMessage = nil
        } catch {
            authMessage = "Appleログインに失敗しました。Firebase設定とApple Sign InのCapabilityを確認してください。"
        }
    }

    @MainActor
    func signInWithGoogle() async {
        do {
            currentUser = try await authService.signInWithGoogle()
            authMessage = nil
        } catch {
            authMessage = "Googleログインに失敗しました。FirebaseのGoogleプロバイダとURL Schemeを確認してください。"
        }
    }

    @MainActor
    func signOut() async {
        do {
            try await authService.signOut()
            currentUser = nil
        } catch {
            authMessage = "ログアウトに失敗しました。"
        }
    }
}
