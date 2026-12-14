import PronounceFlow
import SwiftUI

/// One pronunciation on a card: its label and respelling, its IPA, its note, its marks, and its
/// sources (REQ-UI-11, REQ-UI-12).
internal struct PronunciationRow: View {
    /// The pronunciation.
    internal let pronunciation: CardPronunciation

    /// The pronunciation's lines.
    internal var body: some View {
        VStack(alignment: .leading) {
            // REQ-A11Y-1: VoiceOver reads the label, then the respelling, as one element.
            VStack(alignment: .leading) {
                Text(verbatim: DisplayTexts.label(of: pronunciation))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                if let respelling = pronunciation.respelling {
                    Text(verbatim: respelling)
                        .font(.title3.weight(.semibold))
                }
            }
            .accessibilityElement(children: .combine)
            // REQ-A11Y-1: the IPA is an element of its own.
            Text(verbatim: DisplayTexts.slashed(pronunciation.ipa))
            if let note = pronunciation.note {
                Text(verbatim: note)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            ForEach(pronunciation.flags, id: \.self) { flag in
                flagLabel(flag)
                    .font(.footnote)
            }
            Text(
                verbatim: pronunciation.sourceNames.joined(separator: DisplayTexts.sourceSeparator)
            )
            .font(.footnote)
            .foregroundStyle(.secondary)
        }
    }

    /// A mark in words with an icon, never color alone (REQ-UI-12, REQ-A11Y-3).
    ///
    /// - Parameter flag: The mark.
    /// - Returns: The mark's view.
    private func flagLabel(_ flag: PronunciationFlag) -> some View {
        switch flag {
        case .mayBeWrong:
            Label {
                Text(DisplayTexts.mayBeWrong)
            } icon: {
                Image(systemName: "exclamationmark.triangle")
            }

        case .checked:
            Label {
                Text(DisplayTexts.checked)
            } icon: {
                Image(systemName: "checkmark.seal")
            }
        }
    }
}
