import SwiftUI

/// The app's entry point.
@main
internal struct PronunciationDictApp: App {
    /// The app's windows, each with a search screen of its own (REQ-UI-1, R1-24).
    internal var body: some Scene {
        WindowGroup {
            SearchScreen()
        }
    }
}
