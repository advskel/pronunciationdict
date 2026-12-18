import PronounceFlow
import SwiftUI

/// The app's entry point.
@main
internal struct PronunciationDictApp: App {
    /// The key list, loaded once for the whole app and shared by every window (REQ-SRCH-1,
    /// REQ-UI-3, D-241).
    @State private var keyList = KeyListLoader()

    /// The app's windows, each with a search screen of its own (REQ-UI-1, R1-24).
    internal var body: some Scene {
        WindowGroup {
            SearchScreen(keyList: keyList)
        }
    }
}
