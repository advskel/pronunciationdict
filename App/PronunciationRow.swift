import PronounceFlow
import SwiftUI

/// One pronunciation on a card: its label and respelling, its IPA, its note, its marks, and its
/// sources (REQ-UI-11, REQ-UI-12).
internal struct PronunciationRow: View {
    /// The pronunciation.
    internal let pronunciation: CardPronunciation

    /// Opens Data Sources for a tapped source name (REQ-UI-13); nil where the row shows no
    /// source line or article links, as in Favorites (D-251).
    internal let showSources: (() -> Void)?

    /// The pronunciation's lines.
    internal var body: some View {
        VStack(alignment: .leading) {
            heading
            // REQ-A11Y-1: the IPA is an element of its own.
            // D-168: an original-language IPA stands without slashes.
            Text(verbatim: DisplayTexts.ipa(of: pronunciation))
                // D-331: read as "IPA", then the IPA without slashes.
                .accessibilityLabel(Text(verbatim: DisplayTexts.spokenIPA(pronunciation.ipa)))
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
            }
        }
        .accessibilityElement(children: .combine)
    }

    /// The source names, joined by commas (REQ-UI-12).
    private var sourceLine: some View {
        Text(verbatim: DisplayTexts.sourceLine(of: pronunciation))
            .font(.footnote)
            .foregroundStyle(.secondary)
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
                Button(action: showSources) {
                    sourceLine
                }
                .buttonStyle(.borderless)
                // D-331: VoiceOver says where the button goes.
                .accessibilityHint(Text(DisplayTexts.opensDataSourcesHint))
            } else {
                sourceLine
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
