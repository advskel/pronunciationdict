import PronounceFlow
import PronounceKit
import SwiftUI

/// What a card names, under its spelling: one line for each kind, and for a line with more
/// meanings than it shows a button that opens their full list (REQ-UI-10, D-396, D-430).
internal struct CardNamesView: View {
    /// How far a list's button takes taps above and below its text, which leaves the lines
    /// where they are.
    private static let buttonReach: CGFloat = 10

    /// The space between two lines.
    private static let lineSpace: CGFloat = 8

    /// The card.
    internal let card: EntryCard

    /// The lines whose full list is open.
    @State private var openLines: Set<EntryKind> = []

    /// The lines.
    internal var body: some View {
        // Each line is an element of its own for VoiceOver (REQ-A11Y-1).
        VStack(alignment: .leading, spacing: Self.lineSpace) {
            ForEach(card.names, id: \.kind) { line in
                if openLines.contains(line.kind) {
                    fullList(line)
                } else {
                    NamesLineView(line: line)
                    if line.hiddenCount > 0 {
                        moreButton(line)
                    }
                }
            }
        }
        .font(.cardContext)
        // The view stays when the next result's first card takes its place: that one starts
        // closed.
        .onChange(of: card) { openLines = [] }
    }

    /// The button that opens a line's full list.
    ///
    /// - Parameter line: The line.
    /// - Returns: The button.
    private func moreButton(_ line: KindMeanings) -> some View {
        // REQ-A11Y-4: the list opens at once, without motion.
        Button {
            openLines.insert(line.kind)
        } label: {
            tappable(Text(verbatim: DisplayTexts.moreButton(for: line)))
        }
        .buttonStyle(.borderless)
        .accessibilityLabel(
            Text(verbatim: DisplayTexts.spokenListButton(for: line, isOpen: false)))
    }

    /// A kind's full list: the kind, each meaning on a line of its own with its detail under it,
    /// and the button that closes the list (REQ-UI-10).
    ///
    /// - Parameter line: The kind's meanings.
    /// - Returns: The list's view.
    @ViewBuilder
    private func fullList(_ line: KindMeanings) -> some View {
        TagLineView(tag: DisplayTexts.tag(of: line), title: DisplayTexts.headTitle(of: line))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: DisplayTexts.spokenHead(of: line)))
        ForEach(line.meanings, id: \.self) { meaning in
            VStack(alignment: .leading) {
                if let title = DisplayTexts.title(of: meaning),
                    let spoken = DisplayTexts.title(of: meaning, .spoken)
                {
                    Text(verbatim: title)
                        .accessibilityLabel(Text(verbatim: spoken))
                }
                if let detail = DisplayTexts.detail(of: meaning),
                    let spoken = DisplayTexts.detail(of: meaning, .spoken)
                {
                    secondaryText(detail, spoken: spoken)
                }
            }
            .accessibilityElement(children: .combine)
        }
        Button {
            openLines.remove(line.kind)
        } label: {
            tappable(Text(DisplayTexts.showLess))
        }
        .buttonStyle(.borderless)
        .accessibilityLabel(Text(verbatim: DisplayTexts.spokenListButton(for: line, isOpen: true)))
    }

    /// A list button's text, which takes taps across the card and a little above and below
    /// itself too.
    ///
    /// - Parameter text: The text.
    /// - Returns: The text's view.
    private func tappable(_ text: Text) -> some View {
        text
            .padding(.vertical, Self.buttonReach)
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(.rect)
            .padding(.vertical, -Self.buttonReach)
    }

    /// Dictionary text in the secondary color, with what VoiceOver says for it (D-406).
    ///
    /// - Parameters:
    ///   - text: The text.
    ///   - spoken: What VoiceOver says.
    /// - Returns: The text's view.
    private func secondaryText(_ text: String, spoken: String) -> some View {
        // REQ-SEC-4: dictionary text is shown as plain text only.
        Text(verbatim: text)
            .foregroundStyle(.secondary)
            .accessibilityLabel(Text(verbatim: spoken))
    }
}
