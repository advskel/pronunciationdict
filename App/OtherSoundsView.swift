import PronounceFlow
import SwiftUI

/// A card's other sounds under one heading, "Also said": the American English ones, at most P-UI-2
/// until the user asks for more, then the original-language ones, which always show (REQ-UI-11,
/// REQ-PROD-4, D-430).
internal struct OtherSoundsView: View {
    /// How far the button takes taps above and below its text.
    private static let buttonReach: CGFloat = 10

    /// The card.
    internal let card: EntryCard

    /// Whether the rows show their sources.
    internal let showsSources: Bool

    /// Whether every American English sound shows.
    @State private var showsAll = false

    /// The sounds that show before the originals.
    private var shown: ArraySlice<CardPronunciation> {
        card.otherSounds.prefix(showsAll ? card.otherSounds.count : EntryCard.otherSoundsShown)
    }

    /// How many sounds wait behind the button.
    private var hiddenCount: Int { card.otherSounds.count - EntryCard.otherSoundsShown }

    /// The heading and the rows.
    internal var body: some View {
        VStack(alignment: .leading) {
            Text(DisplayTexts.alsoSaid)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.secondary)
                .accessibilityAddTraits(.isHeader)
            ForEach(shown, id: \.self) { row($0) }
            if hiddenCount > 0 {
                // REQ-A11Y-4: the list opens at once, without motion.
                Button {
                    showsAll.toggle()
                } label: {
                    buttonText
                        .font(.subheadline)
                        .padding(.vertical, Self.buttonReach)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(.rect)
                        .padding(.vertical, -Self.buttonReach)
                }
                .buttonStyle(.borderless)
            }
            ForEach(card.originals, id: \.self) { row($0) }
        }
        // The view stays when the next result's first card takes its place.
        .onChange(of: card) { showsAll = false }
    }

    /// "N more", or "Show less" once every sound shows.
    private var buttonText: Text {
        showsAll
            ? Text(DisplayTexts.showLess)
            : Text(verbatim: DisplayTexts.moreButton(count: hiddenCount))
    }

    /// One sound's row.
    ///
    /// - Parameter pronunciation: The sound.
    /// - Returns: The row.
    private func row(_ pronunciation: CardPronunciation) -> some View {
        OtherSoundRow(
            pronunciation: pronunciation, spelling: card.spelling, showsSources: showsSources)
    }
}
