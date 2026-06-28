import Foundation

struct UserProfile: Identifiable, Codable, Hashable {
    let uid: String
    var name: String
    var icon: String
    var createdAt: Date

    var id: String { uid }
}

struct Track: Identifiable, Codable, Hashable {
    let trackId: String
    var title: String
    var artist: String
    var album: String
    var artwork: String
    var duration: TimeInterval
    var spotifyURL: URL?
    var appleMusicURL: URL?
    var youtubeMusicURL: URL?

    var id: String { trackId }
}

enum CommentCategory: String, CaseIterable, Identifiable, Codable {
    case emotion = "感情"
    case lyrics = "歌詞"
    case vocal = "ボーカル"
    case guitar = "ギター"
    case bass = "ベース"
    case drums = "ドラム"
    case performance = "演奏"
    case other = "その他"

    var id: String { rawValue }

    var symbolName: String {
        switch self {
        case .emotion: "heart.fill"
        case .lyrics: "text.quote"
        case .vocal: "mic.fill"
        case .guitar: "guitars.fill"
        case .bass: "waveform"
        case .drums: "circle.grid.cross.fill"
        case .performance: "music.note.list"
        case .other: "sparkle"
        }
    }
}

struct TrackComment: Identifiable, Codable, Hashable {
    let commentId: String
    var trackId: String
    var uid: String
    var userName: String
    var timestamp: TimeInterval
    var category: CommentCategory
    var text: String
    var createdAt: Date
    var likedUserIDs: Set<String>
    var replies: [CommentReply]

    var id: String { commentId }
    var likeCount: Int { likedUserIDs.count }
}

struct CommentReply: Identifiable, Codable, Hashable {
    let replyId: String
    var commentId: String
    var uid: String
    var userName: String
    var text: String
    var createdAt: Date

    var id: String { replyId }
}

struct PrivateMemo: Identifiable, Codable, Hashable {
    let memoId: String
    var uid: String
    var trackId: String
    var timestamp: TimeInterval
    var memo: String
    var updatedAt: Date

    var id: String { memoId }
}

struct ProfileAnalytics: Codable, Hashable {
    var ratios: [CommentCategory: Double]

    var sortedRatios: [(CommentCategory, Double)] {
        CommentCategory.allCases
            .map { ($0, ratios[$0, default: 0]) }
            .sorted { $0.1 > $1.1 }
    }

    static let empty = ProfileAnalytics(ratios: [:])
}

struct HeatmapSegment: Identifiable, Hashable {
    let index: Int
    let start: TimeInterval
    let end: TimeInterval
    let count: Int
    let dominantCategory: CommentCategory?
    let intensity: Double

    var id: Int { index }
}

extension TimeInterval {
    var minuteSecondText: String {
        let totalSeconds = max(0, Int(self.rounded()))
        return String(format: "%02d:%02d", totalSeconds / 60, totalSeconds % 60)
    }
}
