import AuthenticationServices
import CryptoKit
import FirebaseAuth
import FirebaseCore
import FirebaseFirestore
import Foundation
import GoogleSignIn
import Security
import UIKit

enum FirebaseRepositoryError: Error {
    case missingIdentityToken
    case missingNonce
    case missingClientID
    case missingGoogleToken
    case missingPresenter
}

final class FirebaseAuthService: NSObject, AuthService {
    private var appleContinuation: CheckedContinuation<UserProfile, Error>?
    private var currentNonce: String?

    var currentUser: UserProfile? {
        Auth.auth().currentUser.map { user in
            UserProfile(
                uid: user.uid,
                name: user.displayName ?? "Resone User",
                icon: "person.crop.circle.fill",
                createdAt: user.metadata.creationDate ?? Date()
            )
        }
    }

    func signInWithApple() async throws -> UserProfile {
        try await withCheckedThrowingContinuation { continuation in
            appleContinuation = continuation

            let nonce = randomNonceString()
            currentNonce = nonce

            let provider = ASAuthorizationAppleIDProvider()
            let request = provider.createRequest()
            request.requestedScopes = [.fullName, .email]
            request.nonce = sha256(nonce)

            let controller = ASAuthorizationController(authorizationRequests: [request])
            controller.delegate = self
            controller.presentationContextProvider = self
            controller.performRequests()
        }
    }

    func signInWithGoogle() async throws -> UserProfile {
        guard let clientID = FirebaseApp.app()?.options.clientID else {
            throw FirebaseRepositoryError.missingClientID
        }

        guard let presenter = rootViewController() else {
            throw FirebaseRepositoryError.missingPresenter
        }

        GIDSignIn.sharedInstance.configuration = GIDConfiguration(clientID: clientID)
        let result = try await GIDSignIn.sharedInstance.signIn(withPresenting: presenter)
        guard let idToken = result.user.idToken?.tokenString else {
            throw FirebaseRepositoryError.missingGoogleToken
        }

        let credential = GoogleAuthProvider.credential(
            withIDToken: idToken,
            accessToken: result.user.accessToken.tokenString
        )

        let authResult = try await Auth.auth().signIn(with: credential)
        let profile = userProfile(from: authResult.user)
        try await Firestore.firestore().collection("users").document(profile.uid).setData(profile.firestoreData, merge: true)
        return profile
    }

    func signOut() async throws {
        try Auth.auth().signOut()
    }

    private func userProfile(from user: FirebaseAuth.User, fullName: PersonNameComponents? = nil) -> UserProfile {
        let formattedName = fullName.map(PersonNameComponentsFormatter().string(from:))
        let name = formattedName?.isEmpty == false ? (formattedName ?? "Resone User") : (user.displayName ?? "Resone User")
        return UserProfile(
            uid: user.uid,
            name: name,
            icon: "person.crop.circle.fill",
            createdAt: user.metadata.creationDate ?? Date()
        )
    }

    private func randomNonceString(length: Int = 32) -> String {
        precondition(length > 0)
        let charset = Array("0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._")
        var result = ""
        var remainingLength = length

        while remainingLength > 0 {
            var randoms = [UInt8](repeating: 0, count: 16)
            let status = SecRandomCopyBytes(kSecRandomDefault, randoms.count, &randoms)
            guard status == errSecSuccess else { fatalError("Unable to generate nonce.") }

            randoms.forEach { random in
                if remainingLength == 0 { return }
                if Int(random) < charset.count {
                    result.append(charset[Int(random)])
                    remainingLength -= 1
                }
            }
        }
        return result
    }

    private func sha256(_ input: String) -> String {
        let inputData = Data(input.utf8)
        let hashedData = SHA256.hash(data: inputData)
        return hashedData.map { String(format: "%02x", $0) }.joined()
    }

    private func rootViewController() -> UIViewController? {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap(\.windows)
            .first { $0.isKeyWindow }?
            .rootViewController
    }
}

extension FirebaseAuthService: ASAuthorizationControllerDelegate {
    func authorizationController(controller: ASAuthorizationController, didCompleteWithAuthorization authorization: ASAuthorization) {
        guard let appleIDCredential = authorization.credential as? ASAuthorizationAppleIDCredential else {
            appleContinuation?.resume(throwing: FirebaseRepositoryError.missingIdentityToken)
            appleContinuation = nil
            return
        }

        guard let nonce = currentNonce else {
            appleContinuation?.resume(throwing: FirebaseRepositoryError.missingNonce)
            appleContinuation = nil
            return
        }

        guard let appleIDToken = appleIDCredential.identityToken,
              let idTokenString = String(data: appleIDToken, encoding: .utf8) else {
            appleContinuation?.resume(throwing: FirebaseRepositoryError.missingIdentityToken)
            appleContinuation = nil
            return
        }

        let credential = OAuthProvider.appleCredential(
            withIDToken: idTokenString,
            rawNonce: nonce,
            fullName: appleIDCredential.fullName
        )

        Auth.auth().signIn(with: credential) { [weak self] result, error in
            guard let self else { return }
            if let error {
                appleContinuation?.resume(throwing: error)
            } else if let user = result?.user {
                let profile = userProfile(from: user, fullName: appleIDCredential.fullName)
                Firestore.firestore().collection("users").document(profile.uid).setData(profile.firestoreData, merge: true)
                appleContinuation?.resume(returning: profile)
            } else {
                appleContinuation?.resume(throwing: FirebaseRepositoryError.missingIdentityToken)
            }
            appleContinuation = nil
            currentNonce = nil
        }
    }

    func authorizationController(controller: ASAuthorizationController, didCompleteWithError error: Error) {
        appleContinuation?.resume(throwing: error)
        appleContinuation = nil
        currentNonce = nil
    }
}

extension FirebaseAuthService: ASAuthorizationControllerPresentationContextProviding {
    func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap(\.windows)
            .first { $0.isKeyWindow } ?? UIWindow()
    }
}

final class FirestoreTrackRepository: TrackRepository {
    private let db = Firestore.firestore()
    private let fallback = InMemoryTrackRepository()

    func searchTracks(query: String) async throws -> [Track] {
        let snapshot = try await db.collection("tracks").getDocuments()
        let firestoreTracks = snapshot.documents.compactMap { Track(documentID: $0.documentID, data: $0.data()) }
        let allTracks = firestoreTracks.isEmpty ? try await fallback.searchTracks(query: "") : firestoreTracks
        let normalizedQuery = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard normalizedQuery.isEmpty == false else { return allTracks }

        return allTracks.filter {
            $0.title.lowercased().contains(normalizedQuery)
            || $0.artist.lowercased().contains(normalizedQuery)
            || $0.album.lowercased().contains(normalizedQuery)
        }
    }

    func saveTrackIfNeeded(_ track: Track) async throws {
        try await db.collection("tracks").document(track.trackId).setData(track.firestoreData, merge: true)
    }

    func fetchTrack(id: String) async throws -> Track? {
        let document = try await db.collection("tracks").document(id).getDocument()
        guard let data = document.data() else { return nil }
        return Track(documentID: document.documentID, data: data)
    }
}

final class FirestoreCommentRepository: CommentRepository {
    private let db = Firestore.firestore()

    func fetchComments(trackId: String) async throws -> [TrackComment] {
        let snapshot = try await db.collection("comments")
            .whereField("trackId", isEqualTo: trackId)
            .getDocuments()

        var comments = snapshot.documents.compactMap { TrackComment(documentID: $0.documentID, data: $0.data()) }

        for index in comments.indices {
            comments[index].likedUserIDs = try await fetchLikedUserIDs(commentId: comments[index].commentId)
            comments[index].replies = try await fetchReplies(commentId: comments[index].commentId)
        }

        return comments.sorted { $0.timestamp < $1.timestamp }
    }

    func fetchUserComments(uid: String) async throws -> [TrackComment] {
        let snapshot = try await db.collection("comments")
            .whereField("uid", isEqualTo: uid)
            .getDocuments()

        return snapshot.documents
            .compactMap { TrackComment(documentID: $0.documentID, data: $0.data()) }
            .sorted { $0.createdAt > $1.createdAt }
    }

    func createComment(trackId: String, user: UserProfile, timestamp: TimeInterval, category: CommentCategory, text: String) async throws -> TrackComment {
        let reference = db.collection("comments").document()
        let comment = TrackComment(
            commentId: reference.documentID,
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
        try await reference.setData(comment.firestoreData)
        return comment
    }

    func deleteComment(commentId: String) async throws {
        try await db.collection("comments").document(commentId).delete()
    }

    func toggleLike(commentId: String, uid: String) async throws {
        let reference = db.collection("comments").document(commentId).collection("likes").document(uid)
        let document = try await reference.getDocument()
        if document.exists {
            try await reference.delete()
        } else {
            try await reference.setData(["uid": uid, "createdAt": Timestamp(date: Date())])
        }
    }

    func createReply(commentId: String, user: UserProfile, text: String) async throws -> CommentReply {
        let reference = db.collection("comments").document(commentId).collection("replies").document()
        let reply = CommentReply(
            replyId: reference.documentID,
            commentId: commentId,
            uid: user.uid,
            userName: user.name,
            text: text,
            createdAt: Date()
        )
        try await reference.setData(reply.firestoreData)
        return reply
    }

    private func fetchLikedUserIDs(commentId: String) async throws -> Set<String> {
        let snapshot = try await db.collection("comments").document(commentId).collection("likes").getDocuments()
        return Set(snapshot.documents.map(\.documentID))
    }

    private func fetchReplies(commentId: String) async throws -> [CommentReply] {
        let snapshot = try await db.collection("comments").document(commentId).collection("replies").getDocuments()
        return snapshot.documents
            .compactMap { CommentReply(documentID: $0.documentID, commentId: commentId, data: $0.data()) }
            .sorted { $0.createdAt < $1.createdAt }
    }
}

final class FirestoreMemoRepository: MemoRepository {
    private let db = Firestore.firestore()

    func fetchMemo(uid: String, trackId: String, timestamp: TimeInterval) async throws -> PrivateMemo? {
        let id = memoID(uid: uid, trackId: trackId, timestamp: timestamp)
        let document = try await db.collection("privateMemo").document(id).getDocument()
        guard let data = document.data() else { return nil }
        return PrivateMemo(documentID: document.documentID, data: data)
    }

    func saveMemo(uid: String, trackId: String, timestamp: TimeInterval, memo: String) async throws -> PrivateMemo {
        let id = memoID(uid: uid, trackId: trackId, timestamp: timestamp)
        let value = PrivateMemo(memoId: id, uid: uid, trackId: trackId, timestamp: timestamp, memo: memo, updatedAt: Date())
        try await db.collection("privateMemo").document(id).setData(value.firestoreData, merge: true)
        return value
    }

    private func memoID(uid: String, trackId: String, timestamp: TimeInterval) -> String {
        "\(uid)_\(trackId)_\(Int(timestamp))"
    }
}

private extension UserProfile {
    var firestoreData: [String: Any] {
        [
            "uid": uid,
            "name": name,
            "icon": icon,
            "createdAt": Timestamp(date: createdAt)
        ]
    }
}

private extension Track {
    init?(documentID: String, data: [String: Any]) {
        guard let title = data["title"] as? String,
              let artist = data["artist"] as? String else { return nil }

        self.init(
            trackId: data["trackId"] as? String ?? documentID,
            title: title,
            artist: artist,
            album: data["album"] as? String ?? "",
            artwork: data["artwork"] as? String ?? "music.note",
            duration: data.timeIntervalValue(for: "duration") ?? 0,
            spotifyURL: URL(string: data["spotifyURL"] as? String ?? ""),
            appleMusicURL: URL(string: data["appleMusicURL"] as? String ?? ""),
            youtubeMusicURL: URL(string: data["youtubeMusicURL"] as? String ?? "")
        )
    }

    var firestoreData: [String: Any] {
        var data: [String: Any] = [
            "trackId": trackId,
            "title": title,
            "artist": artist,
            "album": album,
            "artwork": artwork,
            "duration": duration
        ]
        data["spotifyURL"] = spotifyURL?.absoluteString
        data["appleMusicURL"] = appleMusicURL?.absoluteString
        data["youtubeMusicURL"] = youtubeMusicURL?.absoluteString
        return data
    }
}

private extension TrackComment {
    init?(documentID: String, data: [String: Any]) {
        guard let trackId = data["trackId"] as? String,
              let uid = data["uid"] as? String,
              let timestamp = data.timeIntervalValue(for: "timestamp"),
              let categoryRawValue = data["category"] as? String,
              let category = CommentCategory(rawValue: categoryRawValue),
              let text = data["text"] as? String else { return nil }

        self.init(
            commentId: data["commentId"] as? String ?? documentID,
            trackId: trackId,
            uid: uid,
            userName: data["userName"] as? String ?? "Resone User",
            timestamp: timestamp,
            category: category,
            text: text,
            createdAt: (data["createdAt"] as? Timestamp)?.dateValue() ?? Date(),
            likedUserIDs: [],
            replies: []
        )
    }

    var firestoreData: [String: Any] {
        [
            "commentId": commentId,
            "trackId": trackId,
            "uid": uid,
            "userName": userName,
            "timestamp": timestamp,
            "category": category.rawValue,
            "text": text,
            "createdAt": Timestamp(date: createdAt)
        ]
    }
}

private extension CommentReply {
    init?(documentID: String, commentId: String, data: [String: Any]) {
        guard let uid = data["uid"] as? String,
              let text = data["text"] as? String else { return nil }

        self.init(
            replyId: data["replyId"] as? String ?? documentID,
            commentId: commentId,
            uid: uid,
            userName: data["userName"] as? String ?? "Resone User",
            text: text,
            createdAt: (data["createdAt"] as? Timestamp)?.dateValue() ?? Date()
        )
    }

    var firestoreData: [String: Any] {
        [
            "replyId": replyId,
            "commentId": commentId,
            "uid": uid,
            "userName": userName,
            "text": text,
            "createdAt": Timestamp(date: createdAt)
        ]
    }
}

private extension PrivateMemo {
    init?(documentID: String, data: [String: Any]) {
        guard let uid = data["uid"] as? String,
              let trackId = data["trackId"] as? String,
              let timestamp = data.timeIntervalValue(for: "timestamp"),
              let memo = data["memo"] as? String else { return nil }

        self.init(
            memoId: data["memoId"] as? String ?? documentID,
            uid: uid,
            trackId: trackId,
            timestamp: timestamp,
            memo: memo,
            updatedAt: (data["updatedAt"] as? Timestamp)?.dateValue() ?? Date()
        )
    }

    var firestoreData: [String: Any] {
        [
            "memoId": memoId,
            "uid": uid,
            "trackId": trackId,
            "timestamp": timestamp,
            "memo": memo,
            "updatedAt": Timestamp(date: updatedAt)
        ]
    }
}

private extension Dictionary where Key == String, Value == Any {
    func timeIntervalValue(for key: String) -> TimeInterval? {
        if let value = self[key] as? TimeInterval {
            return value
        }
        if let value = self[key] as? NSNumber {
            return value.doubleValue
        }
        return nil
    }
}
