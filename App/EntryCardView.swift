import PronounceFlow
import SwiftUI
import UIKit

/// One card: the spelling, what it names, and each pronunciation (REQ-UI-10), with its Sources
/// button and its star, and Copy and Share too in a long press (REQ-UI-14, D-379, D-439).
internal struct EntryCardView: View {
    /// The space between the Sources button and the star.
    private static let buttonSpace: CGFloat = 24

    /// How far each of the two takes taps around its icon: up to halfway to the other.
    private static let buttonReach: CGFloat = 12

    /// The icon of the Sources button and of its action in the long press.
    private static let sourcesIcon = "text.book.closed"

    /// The card.
    internal let card: EntryCard

    /// Whether the card is a favorite.
    internal let isFavorite: Bool

    /// Adds the card to Favorites or removes it.
    internal let toggleFavorite: () -> Void

    /// The line Copy and Share give (D-252).
    private var copiedLine: String {
        DisplayTexts.copiedLine(of: card)
    }

    /// "from *base*" or "from *part* + *part*", the spellings in italics (REQ-UI-15).
    private var builtFromLine: Text {
        // REQ-SEC-4: the parts are dictionary text, placed in the sentence, never Markdown.
        Text(DisplayTexts.builtFromLine(card.builtFrom))
    }

    /// Where VoiceOver goes after a search: the first card's spelling (D-331); nil for the
    /// other cards.
    internal var focus: AccessibilityFocusState<Bool>.Binding?

    /// The text size, which at accessibility sizes stacks the header (REQ-A11Y-2).
    @Environment(\.dynamicTypeSize)
    private var typeSize

    /// Whether the card's sources are open (REQ-UI-14).
    @State private var showsCardSources = false

    /// The spelling, a heading for VoiceOver (D-331).
    private var spellingText: some View {
        SpellingText(spelling: card.spelling)
            .accessibilityAddTraits(.isHeader)
    }

    /// The spelling, then the Sources button and the star: in a row, or at accessibility sizes
    /// the buttons under the spelling, so a long spelling keeps its room (REQ-A11Y-2).
    @ViewBuilder private var header: some View {
        if typeSize.isAccessibilitySize {
            VStack(alignment: .leading) {
                focused(spellingText)
                headerButtons
            }
        } else {
            HStack(alignment: .firstTextBaseline) {
                focused(spellingText)
                Spacer()
                headerButtons
            }
        }
    }

    /// The Sources button, unless the card is a guess (D-529), then the star, which keeps its place
    /// at the card's right edge.
    private var headerButtons: some View {
        HStack(alignment: .firstTextBaseline, spacing: Self.buttonSpace) {
            if card.hasSources {
                iconButton(DisplayTexts.sources, icon: Self.sourcesIcon) { showsCardSources = true }
            }
            iconButton(
                isFavorite ? DisplayTexts.removeFromFavorites : DisplayTexts.addToFavorites,
                icon: isFavorite ? "star.fill" : "star",
                action: toggleFavorite
            )
        }
    }

    /// The card's lines.
    internal var body: some View {
        VStack(alignment: .leading) {
            header
            CardNamesView(card: card)
            if !card.builtFrom.isEmpty {
                // REQ-UI-15: a built card names what it was built from, in italics (D-248).
                builtFromLine
                    .font(.cardContext)
                    .foregroundStyle(.secondary)
            }
            if let own = card.ownPronunciation {
                PronunciationRow(pronunciation: own, spelling: card.spelling)
                    .padding(.top)
            }
            if !card.otherSounds.isEmpty || !card.originals.isEmpty {
                OtherSoundsView(card: card)
                    .padding(.top)
            }
        }
        // O-252: in the cards' stack, lines that wrap, such as a long source line inside its
        // button, start at the left as they did in a list.
        .multilineTextAlignment(.leading)
        // D-254, D-439: a long press offers the star's action, Copy, Share, and Sources.
        .contextMenu {
            favoriteButton
            copyButton
            shareLink
            if card.hasSources {
                sourcesButton
            }
        }
        .sheet(isPresented: $showsCardSources) {
            CardSourcesScreen(card: card)
        }
    }

    /// The star's action in words, for the long press.
    private var favoriteButton: some View {
        Button(action: toggleFavorite) {
            Label {
                Text(isFavorite ? DisplayTexts.removeFromFavorites : DisplayTexts.addToFavorites)
            } icon: {
                Image(systemName: isFavorite ? "star.slash" : "star")
            }
        }
    }

    /// Copy: the line goes on the pasteboard (D-252).
    private var copyButton: some View {
        Button {
            UIPasteboard.general.string = copiedLine
        } label: {
            Label {
                Text(DisplayTexts.copy)
            } icon: {
                Image(systemName: "doc.on.doc")
            }
        }
    }

    /// Share: the line goes to the share sheet (D-252).
    private var shareLink: some View {
        ShareLink(item: copiedLine) {
            Label {
                Text(DisplayTexts.share)
            } icon: {
                Image(systemName: "square.and.arrow.up")
            }
        }
    }

    /// Sources in words, for the long press.
    private var sourcesButton: some View {
        Button {
            showsCardSources = true
        } label: {
            Label {
                Text(DisplayTexts.sources)
            } icon: {
                Image(systemName: Self.sourcesIcon)
            }
        }
    }

    /// A button of the card's top right, an icon named for VoiceOver, with room around it for a
    /// finger that leaves the layout as it is (REQ-UI-14, D-254, D-439).
    ///
    /// - Parameters:
    ///   - name: Its name.
    ///   - icon: Its icon.
    ///   - action: What a tap does.
    /// - Returns: The button.
    private func iconButton(
        _ name: LocalizedStringResource, icon: String, action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Label {
                Text(name)
            } icon: {
                Image(systemName: icon)
            }
            .labelStyle(.iconOnly)
            .padding(Self.buttonReach)
            .contentShape(.rect)
            .padding(-Self.buttonReach)
        }
        .buttonStyle(.borderless)
    }

    /// A view that VoiceOver moves to after a search, when the card is the first (D-331).
    ///
    /// - Parameter view: The view.
    /// - Returns: The view, bound to the screen's focus if the card has it.
    @ViewBuilder
    private func focused(_ view: some View) -> some View {
        if let focus {
            view.accessibilityFocused(focus)
        } else {
            view
        }
    }
}
