import PronounceFlow
import PronounceKit
import SwiftUI

/// One sound under "Also said": its respelling, its IPA, whose it is, and its Listen button in one
/// compact row, with its marks under it (REQ-UI-11, REQ-UI-12, D-430).
internal struct OtherSoundRow: View {
    /// The pronunciation.
    internal let pronunciation: CardPronunciation

    /// The card's spelling, which the Listen button speaks (REQ-UI-28).
    internal let spelling: String

    /// Whether the row shows its sources.
    internal let showsSources: Bool

    /// The text size, which at accessibility sizes stacks the row (REQ-A11Y-2).
    @Environment(\.dynamicTypeSize)
    private var typeSize

    /// The row.
    internal var body: some View {
        VStack(alignment: .leading) {
            if !pronunciation.language.isAmericanEnglish {
                // REQ-UI-11: how the entry's own language writes and says it (D-472).
                NativeLineView(pronunciation: pronunciation)
            } else if typeSize.isAccessibilitySize {
                texts
                ListenButton(pronunciation: pronunciation, spelling: spelling)
            } else {
                HStack(alignment: .firstTextBaseline) {
                    // A long name goes under the sound instead of being squeezed beside it.
                    ViewThatFits(in: .horizontal) {
                        HStack(alignment: .firstTextBaseline) { texts }
                        VStack(alignment: .leading) { texts }
                    }
                    Spacer(minLength: 0)
                    ListenButton(pronunciation: pronunciation, spelling: spelling)
                }
            }
            PronunciationMarks(pronunciation: pronunciation, showsSources: showsSources)
        }
    }

    /// The respelling, the IPA, and whose the sound is.
    @ViewBuilder private var texts: some View {
        if let respelling = pronunciation.respelling {
            RespellingText(respelling: respelling)
                .font(.body)
        }
        // D-331: how it is read.
        Text(verbatim: DisplayTexts.ipa(of: pronunciation))
            .font(.subheadline)
            .foregroundStyle(.secondary)
            .accessibilityLabel(Text(verbatim: DisplayTexts.spokenIPA(pronunciation.ipa)))
        if let aside = DisplayTexts.aside(of: pronunciation) {
            Text(verbatim: aside)
                .font(.cardContext)
        }
    }
}
