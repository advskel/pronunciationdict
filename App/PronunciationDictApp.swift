import Foundation
import PronounceFallback
import PronounceFlow
import SwiftUI

/// The app's entry point.
@main
internal struct PronunciationDictApp: App {
    /// P-FB-4: Apple's on-phone model answers in a Debug build, and stays off in a Release
    /// build until the evaluation passes it (P-EVAL-4).
    private static var allowsAppleModel: Bool {
        #if DEBUG
            true
        #else
            false
        #endif
    }

    /// The key list, loaded once for the whole app and shared by every window (REQ-SRCH-1,
    /// REQ-UI-3, D-241).
    @State private var keyList = KeyListLoader()

    /// The phone's own data, `user.sqlite` in Application Support, shared by every window
    /// (`04` §5, REQ-UI-3). iOS backs it up as it does any app's data (D-256).
    @State private var userData = UserData(
        url: URL.applicationSupportDirectory.appending(path: "user.sqlite"))

    /// The engines that guess a word the dictionary lacks, the small model loaded once and
    /// shared by every window (REQ-FB-2, A-12).
    @State private var fallback = Fallback.onPhone(includingAppleModel: Self.allowsAppleModel)

    /// The app's windows, each with a search screen of its own (REQ-UI-1, R1-24).
    internal var body: some Scene {
        WindowGroup {
            SearchScreen(keyList: keyList, userData: userData, fallback: fallback)
        }
    }
}
