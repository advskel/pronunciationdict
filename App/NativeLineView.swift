import PronounceFlow
import SwiftUI

/// How a name's own language writes and says it: "Japanese (original) 高橋 ta̠ka̠ha̠ɕi" (REQ-UI-11,
/// D-472 to D-474).
internal struct NativeLineView: View {
    /// The original-language pronunciation.
    internal let pronunciation: CardPronunciation

    /// The line, which wraps as one text.
    private var line: AttributedString {
        // REQ-SEC-4: the spellings and the sounds are dictionary text, never Markdown.
        var text = AttributedString(DisplayTexts.nativeLabel(of: pronunciation))
        text.font = .cardContext
        text.foregroundColor = .secondary
        guard !pronunciation.natives.isEmpty else {
            return text
        }
        return text + AttributedString("  ") + styled
    }

    /// The spellings in the text's own size, and their sounds as every other sound's IPA.
    private var styled: AttributedString {
        var text = DisplayTexts.nativeLine(of: pronunciation)
        text.font = .body
        for run in text.runs
        where run[NativePartAttribute.self] == .sound {
            text[run.range].font = .subheadline
            text[run.range].foregroundColor = .secondary
        }
        return text
    }

    /// The line.
    ///
    /// VoiceOver reads the label, each spelling in its own language, and each sound as
    /// elements of their own (REQ-A11Y-1). An element is identified by its place and not by its
    /// text, since two forms can have the same sound (R8-38).
    internal var body: some View {
        Text(line)
            .accessibilityRepresentation {
                VStack {
                    Text(verbatim: DisplayTexts.nativeLabel(of: pronunciation))
                    ForEach(
                        Array(DisplayTexts.spokenNativeParts(of: pronunciation).enumerated()),
                        id: \.offset
                    ) { _, part in
                        Text(part)
                    }
                }
            }
    }
}
