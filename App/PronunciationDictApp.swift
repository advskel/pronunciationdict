import Foundation
import PronounceFallback
import PronounceFlow
import SwiftUI

/// The app's entry point.
@main
internal struct PronunciationDictApp: App {
    /// The key list, loaded once for the whole app and shared by every window (REQ-SRCH-1,
    /// REQ-UI-3, D-241).
    @State private var keyList = KeyListLoader()

    /// The phone's own data, `user.sqlite` in Application Support, shared by every window
    /// (`04` §5, REQ-UI-3). iOS backs it up as it does any app's data (D-256).
    @State private var userData = UserData(
        url: URL.applicationSupportDirectory.appending(path: "user.sqlite"))

    /// The engines that guess a word the dictionary lacks, the small model loaded once and
    /// shared by every window (REQ-FB-2, A-12).
    ///
    /// Apple's on-phone model is off in every build: it failed the evaluation (P-FB-4,
    /// P-EVAL-4, D-303); only the Debug-only evaluation run asks it (D-294).
    @State private var fallback = Fallback.onPhone(includingAppleModel: false)

    /// The player that speaks a pronunciation with the system's US English voice, one at a time
    /// across every window (REQ-UI-28, REQ-UI-29, D-340).
    @State private var speech = SpeechPlayer(voice: SystemSpeechVoice())

    /// What the user chose to see, kept in `UserDefaults` (REQ-USR-5, D-431).
    @State private var settings = DisplaySettings(store: UserDefaults.standard)

    /// The app's windows, each with a search screen of its own (REQ-UI-1, R1-24).
    internal var body: some Scene {
        WindowGroup {
            SearchScreen(keyList: keyList, userData: userData, fallback: fallback)
                .environment(speech)
                .environment(settings)
        }
    }
}
