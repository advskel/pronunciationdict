import PronounceFlow
import SwiftUI

/// One pronunciation on a card: its label and respelling, its IPA, its Listen button, its note,
/// its marks, and its sources (REQ-UI-11, REQ-UI-12, REQ-UI-22).
internal struct PronunciationRow: View {
    /// The pronunciation.
    internal let pronunciation: CardPronunciation

    /// The card's spelling, which the Listen button speaks (REQ-UI-28).
    internal let spelling: String

    /// Whether the row shows its source line; Favorites shows none (D-251).
    internal let showsSources: Bool

    /// The player that speaks a pronunciation, shared by every window (D-340).
    @Environment(SpeechPlayer.self)
    private var speech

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
                listenButton
            } else {
                HStack(alignment: .respellingLine) {
                    VStack(alignment: .leading) {
                        heading
                        ipaLine
                    }
                    Spacer()
                    listenButton
                }
            }
            if let note = pronunciation.note {
                Text(verbatim: note)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            ForEach(pronunciation.flags, id: \.self) { flag in
                flagLabel(flag)
                    .font(.footnote)
            }
            if showsSources {
                sourceLine
            }
        }
    }

    /// The label, then the respelling, which VoiceOver reads as one element (REQ-A11Y-1).
    private var heading: some View {
        VStack(alignment: .leading) {
            Text(verbatim: DisplayTexts.label(of: pronunciation))
                .font(.caption)
                .foregroundStyle(.secondary)
            if let respelling = pronunciation.respelling {
                Text(verbatim: respelling)
                    .font(.title3.weight(.semibold))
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

    /// The Listen button, a speaker icon named "Listen", on an American English pronunciation
    /// when the phone has a US English voice; nothing moves while it plays (REQ-UI-22,
    /// REQ-UI-28, REQ-A11Y-4, D-336).
    @ViewBuilder private var listenButton: some View {
        if let ipa = pronunciation.americanIPA, speech.canSpeak(ipa) {
            Button {
                speech.speak(ipa, spelling: spelling)
            } label: {
                Label {
                    Text(DisplayTexts.listen)
                } icon: {
                    Image(systemName: "speaker.wave.2")
                }
                .labelStyle(.iconOnly)
            }
            .buttonStyle(.borderless)
            .alignmentGuide(.respellingLine) { $0[VerticalAlignment.center] }
        }
    }

    /// The source line, "Source:" or "Sources:" and the names, where only the name Wikipedia
    /// is a link, to the pronunciation's article (REQ-UI-12, REQ-UI-13, D-378).
    private var sourceLine: some View {
        // REQ-SEC-4: the names are dictionary text, placed in the sentence, never Markdown.
        Text(DisplayTexts.sourceLabel(of: pronunciation))
            .font(.footnote)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.leading)
    }

    /// A mark in words with an icon, never color alone (REQ-UI-12, REQ-A11Y-3).
    ///
    /// - Parameter flag: The mark.
    /// - Returns: The mark's view.
    private func flagLabel(_ flag: PronunciationFlag) -> some View {
        Label {
            Text(DisplayTexts.text(of: flag))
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
