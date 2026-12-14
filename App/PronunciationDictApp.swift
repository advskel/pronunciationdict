import PronounceFlow
import SwiftUI

/// The app's entry point.
@main
internal struct PronunciationDictApp: App {
    /// The state behind the search screen, on the dictionary in the app bundle (REQ-DB-1,
    /// D-124).
    @State private var model = SearchModel(
        dictionaryURL: Bundle.main.url(forResource: "dictionary", withExtension: "sqlite"))

    /// The app's one window, which shows the search screen (REQ-UI-1).
    internal var body: some Scene {
        WindowGroup {
            SearchScreen(model: model)
        }
    }
}
