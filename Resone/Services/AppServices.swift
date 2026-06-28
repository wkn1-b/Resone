import Foundation

protocol AuthService {
    var currentUser: UserProfile? { get }
    func signInWithApple() async throws -> UserProfile
    func signInWithGoogle() async throws -> UserProfile
    func signOut() async throws
}

protocol TrackRepository {
    func searchTracks(query: String) async throws -> [Track]
    func saveTrackIfNeeded(_ track: Track) async throws
    func fetchTrack(id: String) async throws -> Track?
}

protocol CommentRepository {
    func fetchComments(trackId: String) async throws -> [TrackComment]
    func fetchUserComments(uid: String) async throws -> [TrackComment]
    func createComment(trackId: String, user: UserProfile, timestamp: TimeInterval, category: CommentCategory, text: String) async throws -> TrackComment
    func deleteComment(commentId: String) async throws
    func toggleLike(commentId: String, uid: String) async throws
    func createReply(commentId: String, user: UserProfile, text: String) async throws -> CommentReply
}

protocol MemoRepository {
    func fetchMemo(uid: String, trackId: String, timestamp: TimeInterval) async throws -> PrivateMemo?
    func saveMemo(uid: String, trackId: String, timestamp: TimeInterval, memo: String) async throws -> PrivateMemo
}

struct AnalyticsService {
    func makeHeatmap(track: Track, comments: [TrackComment], segmentCount: Int = 28) -> [HeatmapSegment] {
        let segmentDuration = max(track.duration / Double(segmentCount), 1)
        let maxCount = max(1, comments.count)

        return (0..<segmentCount).map { index in
            let start = Double(index) * segmentDuration
            let end = min(track.duration, start + segmentDuration)
            let segmentComments = comments.filter { $0.timestamp >= start && $0.timestamp < end }
            let dominantCategory = dominantCategory(in: segmentComments)
            return HeatmapSegment(
                index: index,
                start: start,
                end: end,
                count: segmentComments.count,
                dominantCategory: dominantCategory,
                intensity: min(1, Double(segmentComments.count) / Double(maxCount) * 3)
            )
        }
    }

    func makeProfileAnalytics(comments: [TrackComment]) -> ProfileAnalytics {
        guard !comments.isEmpty else { return .empty }

        let counts = Dictionary(grouping: comments, by: \.category).mapValues(\.count)
        let total = Double(comments.count)
        var ratios: [CommentCategory: Double] = [:]
        CommentCategory.allCases.forEach { category in
            ratios[category] = Double(counts[category, default: 0]) / total
        }
        return ProfileAnalytics(ratios: ratios)
    }

    private func dominantCategory(in comments: [TrackComment]) -> CommentCategory? {
        Dictionary(grouping: comments, by: \.category)
            .map { ($0.key, $0.value.count) }
            .max { $0.1 < $1.1 }?
            .0
    }
}

final class MockAuthService: AuthService {
    private(set) var currentUser: UserProfile?

    func signInWithApple() async throws -> UserProfile {
        let user = UserProfile(uid: "demo-user", name: "Yuna", icon: "person.crop.circle.fill", createdAt: Date())
        currentUser = user
        return user
    }

    func signInWithGoogle() async throws -> UserProfile {
        let user = UserProfile(uid: "demo-google-user", name: "Music Lover", icon: "person.crop.circle.badge.checkmark", createdAt: Date())
        currentUser = user
        return user
    }

    func signOut() async throws {
        currentUser = nil
    }
}

final class InMemoryTrackRepository: TrackRepository {
    private var tracks = SampleData.tracks

    func searchTracks(query: String) async throws -> [Track] {
        let normalizedQuery = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !normalizedQuery.isEmpty else { return tracks }

        return tracks.filter {
            $0.title.lowercased().contains(normalizedQuery)
            || $0.artist.lowercased().contains(normalizedQuery)
            || $0.album.lowercased().contains(normalizedQuery)
        }
    }

    func saveTrackIfNeeded(_ track: Track) async throws {
        guard tracks.contains(where: { $0.trackId == track.trackId }) == false else { return }
        tracks.append(track)
    }

    func fetchTrack(id: String) async throws -> Track? {
        tracks.first { $0.trackId == id }
    }
}

final class InMemoryCommentRepository: CommentRepository {
    private var comments = SampleData.comments

    func fetchComments(trackId: String) async throws -> [TrackComment] {
        comments
            .filter { $0.trackId == trackId }
            .sorted { $0.timestamp < $1.timestamp }
    }

    func fetchUserComments(uid: String) async throws -> [TrackComment] {
        comments
            .filter { $0.uid == uid }
            .sorted { $0.createdAt > $1.createdAt }
    }

    func createComment(trackId: String, user: UserProfile, timestamp: TimeInterval, category: CommentCategory, text: String) async throws -> TrackComment {
        let comment = TrackComment(
            commentId: UUID().uuidString,
            trackId: trackId,
            uid: user.uid,
            userName: user.name,
            timestamp: timestamp,
            category: category,
            text: text,
            createdAt: Date(),
            likedUserIDs: [],
            replies: []
        )
        comments.append(comment)
        return comment
    }

    func deleteComment(commentId: String) async throws {
        comments.removeAll { $0.commentId == commentId }
    }

    func toggleLike(commentId: String, uid: String) async throws {
        guard let index = comments.firstIndex(where: { $0.commentId == commentId }) else { return }
        if comments[index].likedUserIDs.contains(uid) {
            comments[index].likedUserIDs.remove(uid)
        } else {
            comments[index].likedUserIDs.insert(uid)
        }
    }

    func createReply(commentId: String, user: UserProfile, text: String) async throws -> CommentReply {
        let reply = CommentReply(
            replyId: UUID().uuidString,
            commentId: commentId,
            uid: user.uid,
            userName: user.name,
            text: text,
            createdAt: Date()
        )
        guard let index = comments.firstIndex(where: { $0.commentId == commentId }) else { return reply }
        comments[index].replies.append(reply)
        return reply
    }
}

final class InMemoryMemoRepository: MemoRepository {
    private var memos: [String: PrivateMemo] = [:]

    func fetchMemo(uid: String, trackId: String, timestamp: TimeInterval) async throws -> PrivateMemo? {
        memos[memoID(uid: uid, trackId: trackId, timestamp: timestamp)]
    }

    func saveMemo(uid: String, trackId: String, timestamp: TimeInterval, memo: String) async throws -> PrivateMemo {
        let id = memoID(uid: uid, trackId: trackId, timestamp: timestamp)
        let value = PrivateMemo(memoId: id, uid: uid, trackId: trackId, timestamp: timestamp, memo: memo, updatedAt: Date())
        memos[id] = value
        return value
    }

    private func memoID(uid: String, trackId: String, timestamp: TimeInterval) -> String {
        "\(uid)_\(trackId)_\(Int(timestamp))"
    }
}

enum SampleData {
    static let tracks: [Track] = [
        Track(
            trackId: "midnight-echoes",
            title: "Midnight Echoes",
            artist: "Resona Girls",
            album: "Feel the Music",
            artwork: "sparkles",
            duration: 238,
            spotifyURL: URL(string: "https://open.spotify.com/"),
            appleMusicURL: URL(string: "https://music.apple.com/"),
            youtubeMusicURL: URL(string: "https://music.youtube.com/")
        ),
        Track(
            trackId: "blue-bassline",
            title: "Blue Bassline",
            artist: "After School Session",
            album: "Clubroom Tapes",
            artwork: "waveform.circle.fill",
            duration: 204,
            spotifyURL: URL(string: "https://open.spotify.com/"),
            appleMusicURL: URL(string: "https://music.apple.com/"),
            youtubeMusicURL: URL(string: "https://music.youtube.com/")
        ),
        Track(
            trackId: "orange-stage",
            title: "Orange Stage",
            artist: "Light Band",
            album: "Last Chorus",
            artwork: "music.mic.circle.fill",
            duration: 271,
            spotifyURL: URL(string: "https://open.spotify.com/"),
            appleMusicURL: URL(string: "https://music.apple.com/"),
            youtubeMusicURL: URL(string: "https://music.youtube.com/")
        )
    ]

    static let comments: [TrackComment] = [
        TrackComment(commentId: "c1", trackId: "midnight-echoes", uid: "sample-a", userName: "lyric note", timestamp: 43, category: .lyrics, text: "ここで言葉の視点が急に近くなる感じがして、曲の景色が変わる。", createdAt: Date().addingTimeInterval(-3600), likedUserIDs: ["demo-user"], replies: []),
        TrackComment(commentId: "c2", trackId: "midnight-echoes", uid: "sample-b", userName: "bass side", timestamp: 82, category: .bass, text: "ベースが半拍だけ前に出るところ、心拍が速くなるみたいで好き。", createdAt: Date().addingTimeInterval(-2800), likedUserIDs: [], replies: []),
        TrackComment(commentId: "c3", trackId: "midnight-echoes", uid: "sample-c", userName: "voice fan", timestamp: 126, category: .vocal, text: "息の抜き方で寂しさが残る。サビ前なのに静かに刺さる。", createdAt: Date().addingTimeInterval(-1900), likedUserIDs: ["sample-a", "demo-user"], replies: []),
        TrackComment(commentId: "c4", trackId: "blue-bassline", uid: "sample-b", userName: "bass side", timestamp: 64, category: .bass, text: "このフレーズだけで曲の温度が一段下がる。", createdAt: Date().addingTimeInterval(-1600), likedUserIDs: [], replies: []),
        TrackComment(commentId: "c5", trackId: "orange-stage", uid: "sample-d", userName: "drum talk", timestamp: 148, category: .drums, text: "フィルインの入り方がライブの照明みたい。", createdAt: Date().addingTimeInterval(-1200), likedUserIDs: [], replies: [])
    ]
}
