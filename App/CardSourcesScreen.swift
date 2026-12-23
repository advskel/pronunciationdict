import PronounceFlow
import SwiftUI

/// The sources of a card's sounds, opened by its Sources button or from its long press, so that
/// every entry leads to its Wikipedia article (REQ-UI-14, D-439, `09` §2).
internal struct CardSourcesScreen: View {
    /// The card.
    internal let card: EntryCard

    /// Closes the sheet.
    @Environment(\.dismiss)
    private var dismiss

    /// The sounds, each with its sources.
    internal var body: some View {
        NavigationStack {
            List(card.pronunciations, id: \.self) { pronunciation in
                OtherSoundRow(
                    pronunciation: pronunciation, spelling: card.spelling, showsSources: true)
            }
            .navigationTitle(Text(DisplayTexts.sources))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        dismiss()
                    } label: {
                        Text(DisplayTexts.done)
                    }
                }
            }
        }
    }
}
