import PronounceFlow
import SwiftUI

/// A card's own pronunciation: any label that says whose it is, its respelling in bold, its IPA,
/// its Listen button, its note, and its warning (REQ-UI-11, REQ-UI-12, REQ-UI-22, D-441).
internal struct PronunciationRow: View {
    /// The pronunciation.
    internal let pronunciation: CardPronunciation

    /// The card's spelling, which the Listen button speaks (REQ-UI-28).
    internal let spelling: String

    /// The text size, which at accessibility sizes puts the Listen button under the respelling
    /// (REQ-A11Y-2, D-335).
    @Environment(\.dynamicTypeSize)
    private var typeSize

    /// The pronunciation's lines.
    internal var body: some View {
        VStack(alignment: .leading) {
            // D-335: the Listen button ends the respelling line, or at accessibility sizes
            // stands under it. Either way VoiceOver reads it after the IPA (D-336).
            if typeSize.isAccessibilitySize {
                heading
                ipaLine
                ListenButton(pronunciation: pronunciation, spelling: spelling)
            } else {
                HStack(alignment: .respellingLine) {
                    VStack(alignment: .leading) {
                        heading
                        ipaLine
                    }
                    // D-336: read whole before the button beside it, which stands higher than
                    // the IPA and would come between the two.
                    .accessibilityElement(children: .contain)
                    Spacer()
                    ListenButton(pronunciation: pronunciation, spelling: spelling)
                        .alignmentGuide(.respellingLine) { $0[VerticalAlignment.center] }
                }
            }
            if let note = pronunciation.note {
                Text(verbatim: note)
                    .font(.cardContext)
            }
            PronunciationMarks(pronunciation: pronunciation, showsSources: false)
        }
    }

    /// Any label, then the respelling, which VoiceOver reads as one element (REQ-A11Y-1).
    private var heading: some View {
        VStack(alignment: .leading) {
            if let label = DisplayTexts.label(of: pronunciation) {
                Text(verbatim: label)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            if let respelling = pronunciation.respelling {
                RespellingText(respelling: respelling)
                    .font(.cardRespelling)
                    .alignmentGuide(.respellingLine) { $0[VerticalAlignment.center] }
            }
        }
        .accessibilityElement(children: .combine)
    }

    /// The IPA, an element of its own (REQ-A11Y-1).
    private var ipaLine: some View {
        // D-168: an original-language IPA stands without slashes.
        Text(verbatim: DisplayTexts.ipa(of: pronunciation))
            // D-331: read as "IPA", then the IPA without slashes.
            .accessibilityLabel(Text(verbatim: DisplayTexts.spokenIPA(pronunciation.ipa)))
    }
}
