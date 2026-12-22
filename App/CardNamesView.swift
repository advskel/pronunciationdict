import PronounceFlow
import PronounceKit
import SwiftUI

/// What a card names, under its spelling: one line for each kind, and for a kind with more
/// meanings than its line shows a button that opens their full list (REQ-UI-10, D-396).
internal struct CardNamesView: View {
    /// How far a list's button takes taps above and below its text, which leaves the lines
    /// where they are.
    private static let buttonReach: CGFloat = 10

    /// The card.
    internal let card: EntryCard

    /// The kinds whose full list is open.
    @State private var openKinds: Set<EntryKind> = []

    /// The lines.
    internal var body: some View {
        // Each line is an element of its own for VoiceOver (REQ-A11Y-1).
        VStack(alignment: .leading) {
            ForEach(card.names, id: \.kind) { line in
                if openKinds.contains(line.kind) {
                    fullList(line)
                } else {
                    namesLine(line)
                }
            }
            if let detail = card.onlyMeaning.flatMap({ DisplayTexts.detail(of: $0) }),
                let spoken = card.onlyMeaning.flatMap({ DisplayTexts.detail(of: $0, .spoken) })
            {
                secondaryText(detail, spoken: spoken)
            }
        }
        .font(.subheadline)
        // The view stays when the next result's first card takes its place: that one starts
        // closed.
        .onChange(of: card) { openKinds = [] }
    }

    /// A kind's line, with the button that opens its full list when it does not name them all.
    ///
    /// - Parameter line: The kind's meanings.
    /// - Returns: The line's view.
    @ViewBuilder
    private func namesLine(_ line: KindMeanings) -> some View {
        secondaryText(
            DisplayTexts.namesLine(of: line), spoken: DisplayTexts.namesLine(of: line, .spoken))
        if line.hiddenCount > 0 {
            // REQ-A11Y-4: the list opens at once, without motion.
            Button {
                openKinds.insert(line.kind)
            } label: {
                tappable(Text(verbatim: DisplayTexts.moreButton(for: line)))
            }
            .buttonStyle(.borderless)
            .accessibilityLabel(
                Text(verbatim: DisplayTexts.spokenListButton(for: line, isOpen: false)))
        }
    }

    /// A kind's full list: the kind, each meaning on a line of its own with its detail under it,
    /// and the button that closes the list (REQ-UI-10).
    ///
    /// - Parameter line: The kind's meanings.
    /// - Returns: The list's view.
    @ViewBuilder
    private func fullList(_ line: KindMeanings) -> some View {
        Text(verbatim: DisplayTexts.kindName(of: line.kind))
            .foregroundStyle(.secondary)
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
            openKinds.remove(line.kind)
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
