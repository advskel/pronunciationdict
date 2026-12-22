import PronounceFlow
import SwiftUI
import UIKit

/// One card: the spelling, what it names, and each pronunciation (REQ-UI-10), with a favorite
/// star, and Copy, Share, and Sources in a long press (REQ-UI-14, D-379, D-431).
internal struct EntryCardView: View {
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

    /// What the user chose to see, shared by every window (REQ-UI-18, D-431).
    @Environment(DisplaySettings.self)
    private var settings

    /// Whether the card's sources are open (REQ-UI-14).
    @State private var showsCardSources = false

    /// The spelling, a heading for VoiceOver (D-331).
    private var spellingText: some View {
        // REQ-SEC-4: dictionary text is shown as plain text only.
        Text(verbatim: card.spelling)
            .font(.title2.bold())
            .accessibilityAddTraits(.isHeader)
    }

    /// The spelling, then the star and the menu: in a row, or at accessibility sizes the
    /// buttons under the spelling, so a long spelling keeps its room (REQ-A11Y-2).
    @ViewBuilder private var header: some View {
        if typeSize.isAccessibilitySize {
            VStack(alignment: .leading) {
                focused(spellingText)
                starButton
            }
        } else {
            HStack(alignment: .firstTextBaseline) {
                focused(spellingText)
                Spacer()
                starButton
            }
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
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            if let own = card.ownPronunciation {
                PronunciationRow(
                    pronunciation: own,
                    spelling: card.spelling,
                    showsSources: settings.showsSources
                )
                .padding(.top)
            }
            if !card.otherSounds.isEmpty || !card.originals.isEmpty {
                OtherSoundsView(card: card, showsSources: settings.showsSources)
                    .padding(.top)
            }
        }
        // O-252: in the cards' stack, lines that wrap, such as a long source line inside its
        // button, start at the left as they did in a list.
        .multilineTextAlignment(.leading)
        // D-254, D-431: a long press offers the star's action, Copy, Share, and Sources.
        .contextMenu {
            favoriteButton
            copyButton
            shareLink
            sourcesButton
        }
        .sheet(isPresented: $showsCardSources) {
            CardSourcesScreen(card: card)
        }
    }

    /// The star at the card's top right (D-254).
    private var starButton: some View {
        Button(action: toggleFavorite) {
            Label {
                Text(isFavorite ? DisplayTexts.removeFromFavorites : DisplayTexts.addToFavorites)
            } icon: {
                Image(systemName: isFavorite ? "star.fill" : "star")
            }
            .labelStyle(.iconOnly)
        }
        .buttonStyle(.borderless)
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

    /// Sources: where each of the card's sounds comes from (D-431).
    private var sourcesButton: some View {
        Button {
            showsCardSources = true
        } label: {
            Label {
                Text(DisplayTexts.sources)
            } icon: {
                Image(systemName: "text.book.closed")
            }
        }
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
