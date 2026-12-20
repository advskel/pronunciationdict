import PronounceFlow
import SwiftUI
import UIKit

/// One entry card: the spelling, the kind and context, the detail, and each pronunciation
/// (REQ-UI-10), with a favorite star and a menu of Copy and Share (REQ-UI-14, D-254).
internal struct EntryCardView: View {
    /// The card.
    internal let card: EntryCard

    /// Whether the card is a favorite.
    internal let isFavorite: Bool

    /// Adds the card to Favorites or removes it.
    internal let toggleFavorite: () -> Void

    /// Opens Data Sources, for a tapped source name (REQ-UI-13).
    internal let showSources: () -> Void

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
                HStack {
                    starButton
                    actionsMenu
                }
            }
        } else {
            HStack(alignment: .firstTextBaseline) {
                focused(spellingText)
                Spacer()
                starButton
                actionsMenu
            }
        }
    }

    /// The card's lines.
    internal var body: some View {
        VStack(alignment: .leading) {
            header
            Text(verbatim: DisplayTexts.kindLine(of: card))
                .font(.subheadline)
                .foregroundStyle(.secondary)
            if !card.builtFrom.isEmpty {
                // REQ-UI-15: a built card names what it was built from, in italics (D-248).
                builtFromLine
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else if let detail = card.detail {
                Text(verbatim: detail)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            ForEach(Array(card.pronunciations.enumerated()), id: \.offset) { _, pronunciation in
                PronunciationRow(
                    pronunciation: pronunciation, spelling: card.spelling, showSources: showSources
                )
                .padding(.top)
            }
        }
        // D-254: a long press offers the star's action, Copy, and Share.
        .contextMenu {
            favoriteButton
            copyButton
            shareLink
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

    /// The menu beside the star, with Copy and Share (D-254).
    private var actionsMenu: some View {
        Menu {
            copyButton
            shareLink
        } label: {
            Label {
                Text(DisplayTexts.moreActions)
            } icon: {
                Image(systemName: "ellipsis.circle")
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
