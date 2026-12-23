import PronounceKit
import SwiftUI

/// A respelling, with a line under the th of *this* (REQ-UI-11, REQ-UI-27, D-443).
internal struct RespellingText: View {
    /// The respelling.
    internal let respelling: Respelling

    /// The letters, the line being the text's own underline, in the text's color.
    private var letters: AttributedString {
        respelling.runs.reduce(into: AttributedString()) { text, run in
            // REQ-SEC-4: the letters are shown as they are, never read as Markdown.
            var piece = AttributedString(run.letters)
            if run.isUnderlined {
                piece.underlineStyle = .single
            }
            text += piece
        }
    }

    /// The letters, which VoiceOver is given without the line and with ī in letters that the voice
    /// reads right (REQ-A11Y-1, D-451).
    internal var body: some View {
        Text(letters)
            .accessibilityLabel(Text(verbatim: respelling.spoken))
    }
}
