import PronounceFlow
import SwiftUI

/// A card's main sounds, each large with its Listen button, and under several a line that says that
/// all are common (REQ-UI-11, REQ-UI-34, D-541).
internal struct MainSoundsView: View {
    /// The card.
    internal let card: EntryCard

    /// The sounds, then the line.
    internal var body: some View {
        ForEach(card.mainSounds, id: \.self) { sound in
            PronunciationRow(pronunciation: sound, spelling: card.spelling)
                .padding(.top)
        }
        if let line = DisplayTexts.mainSoundsLine(of: card) {
            Text(verbatim: line)
                .font(.cardContext)
                .foregroundStyle(.secondary)
        }
    }
}
