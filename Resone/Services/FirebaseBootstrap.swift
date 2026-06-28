import FirebaseCore
import Foundation

enum FirebaseBootstrap {
    private static var didConfigure = false

    static func configureIfNeeded() {
        guard didConfigure == false else { return }
        guard FirebaseServiceNotes.isConfigured else { return }
        guard FirebaseApp.app() == nil else {
            didConfigure = true
            return
        }

        FirebaseApp.configure()
        didConfigure = true
    }
}
