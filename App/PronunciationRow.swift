import PronounceFlow
import SwiftUI

/// One pronunciation on a card: its label and respelling, its IPA, its Listen button, its note,
/// its marks, and its sources (REQ-UI-11, REQ-UI-12, REQ-UI-22).
internal struct PronunciationRow: View {
    /// The pronunciation.
    internal let pronunciation: CardPronunciation

    /// The card's spelling, which the Listen button speaks (REQ-UI-28).
    internal let spelling: String

    /// Opens Data Sources for a tapped source name (REQ-UI-13); nil where the row shows no
    /// source line or article links, as in Favorites (D-251).
    internal let showSources: (() -> Void)?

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
            if let showSources {
                sources(showSources)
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

    /// The source names, joined by commas (REQ-UI-12).
    private var sourceLine: some View {
        Text(verbatim: DisplayTexts.sourceLine(of: pronunciation))
            .font(.footnote)
    }

    /// The source line, a button that opens Data Sources, and the Wikipedia article links
    /// (REQ-UI-12, REQ-UI-13).
    ///
    /// A guess's line names its engines and is plain text (D-259).
    ///
    /// - Parameter showSources: Opens Data Sources.
    /// - Returns: The lines.
    private func sources(_ showSources: @escaping () -> Void) -> some View {
        VStack(alignment: .leading) {
            if pronunciation.opensDataSources {
                // R4-35: the line takes the full accent, which meets P-UI-1; a hierarchical
                // style would draw it at part strength inside the button.
                Button(action: showSources) {
                    sourceLine
                }
                .buttonStyle(.borderless)
                // D-331: VoiceOver says where the button goes.
                .accessibilityHint(Text(DisplayTexts.opensDataSourcesHint))
            } else {
                sourceLine
                    .foregroundStyle(.secondary)
            }
            // REQ-UI-13, D-159: each Wikipedia article opens in the browser (REQ-PRIV-3).
            ForEach(pronunciation.wikipediaArticles, id: \.self) { article in
                if let url = article.url {
                    Link(destination: url) {
                        Text(verbatim: DisplayTexts.articleLine(of: article))
                    }
                    .font(.footnote)
                    .buttonStyle(.borderless)
                }
            }
        }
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
