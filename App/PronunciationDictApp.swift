import Foundation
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

    /// The app's windows, each with a search screen of its own (REQ-UI-1, R1-24).
    internal var body: some Scene {
        WindowGroup {
            SearchScreen(keyList: keyList, userData: userData)
        }
    }
}
