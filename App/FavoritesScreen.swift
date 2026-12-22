import PronounceFlow
import SwiftUI

/// Favorites: every starred card, newest first, each showing its first pronunciation, with a
/// swipe to remove it (REQ-UI-17, D-251).
internal struct FavoritesScreen: View {
    /// The phone's own data.
    internal let userData: UserData

    /// Looks up a tapped favorite afresh (REQ-UI-17).
    internal let open: (FavoriteItem) -> Void

    /// The list, or the line that says there is none.
    internal var body: some View {
        NavigationStack {
            Group {
                if userData.favorites.isEmpty {
                    Text(DisplayTexts.noFavorites)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding()
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                } else {
                    list
                }
            }
            .navigationTitle(Text(DisplayTexts.favorites))
        }
    }

    /// The favorites.
    private var list: some View {
        List {
            ForEach(userData.favorites, id: \.key) { item in
                // The row holds VoiceOver elements of its own, its spelling a button.
                // swiftlint:disable:next accessibility_trait_for_button
                row(item)
                    // REQ-A11Y-1: a tap anywhere opens the favorite, while VoiceOver reads
                    // the spelling (a button) and the IPA apart, as on a card. The row spans
                    // its width first, so that it takes a tap at every text size (R4-38).
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                    .onTapGesture { open(item) }
                    .swipeActions {
                        Button(role: .destructive) {
                            Task { await userData.remove(item) }
                        } label: {
                            Text(DisplayTexts.remove)
                        }
                    }
            }
        }
    }

    /// A favorite's row: the spelling, the first line of what it names, and the first
    /// pronunciation as a card shows it, without its source line or article links (D-251).
    ///
    /// A favorite whose copy cannot be read shows its spelling and the line of its kind and
    /// context, which its key keeps (R3-7).
    ///
    /// - Parameter item: The favorite.
    /// - Returns: The row.
    private func row(_ item: FavoriteItem) -> some View {
        VStack(alignment: .leading) {
            // REQ-SEC-4: the copy's text is shown as plain text only.
            VStack(alignment: .leading) {
                Text(verbatim: item.spelling)
                    .font(.headline)
                Text(verbatim: DisplayTexts.namesLine(of: item))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .accessibilityLabel(Text(verbatim: DisplayTexts.namesLine(of: item, .spoken)))
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { open(item) }
            if let card = item.card, let first = card.pronunciations.first {
                // D-335: its Listen button is a target of its own; a tap elsewhere opens it.
                PronunciationRow(pronunciation: first, spelling: card.spelling, showsSources: false)
            }
        }
        .accessibilityElement(children: .contain)
    }
}
