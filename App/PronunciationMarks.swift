import PronounceFlow
import SwiftUI

/// What stands under a pronunciation: its warning, always, and in the sheet of a card's sources its
/// source line and the "Checked" mark (REQ-UI-12 to -14, D-439).
internal struct PronunciationMarks: View {
    /// The pronunciation.
    internal let pronunciation: CardPronunciation

    /// Whether the sources show.
    internal let showsSources: Bool

    /// The marks.
    internal var body: some View {
        ForEach(pronunciation.flags, id: \.self) { flag in
            if showsSources || flag != .checked {
                mark(flag)
                    .font(.footnote)
            }
        }
        if showsSources {
            // REQ-SEC-4: the names are dictionary text, placed in the sentence, never Markdown.
            // Only the name Wikipedia is a link, to the pronunciation's article (D-378).
            Text(DisplayTexts.sourceLabel(of: pronunciation))
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.leading)
        }
    }

    /// A mark in words with an icon, never color alone (REQ-UI-12, REQ-A11Y-3).
    ///
    /// - Parameter flag: The mark.
    /// - Returns: The mark's view.
    private func mark(_ flag: PronunciationFlag) -> some View {
        Label {
            Text(DisplayTexts.text(of: flag, on: pronunciation))
        } icon: {
            switch flag {
            case .mayBeWrong:
                Image(systemName: "exclamationmark.triangle")

            case .checked:
                Image(systemName: "checkmark.seal")
            }
        }
    }
}
