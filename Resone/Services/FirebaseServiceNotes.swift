import Foundation

enum FirebaseServiceNotes {
    static let expectedCollections = [
        "users",
        "tracks",
        "comments",
        "profileAnalytics",
        "privateMemo"
    ]

    static var isConfigured: Bool {
        Bundle.main.path(forResource: "GoogleService-Info", ofType: "plist") != nil
    }
}
