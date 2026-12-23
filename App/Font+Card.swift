import SwiftUI

/// P-UI-5: the styles of a card's texts, the entry large, how it is said in bold, and what it
/// names small, so that each is found at a glance (REQ-UI-27, D-441).
extension Font {
    /// A card's spelling, large and in regular weight, then what it takes when it is too long for
    /// one line.
    internal static let cardSpellings: [Font] = [.largeTitle, .title, .title2]

    /// A favorite's spelling, the size of its pronunciation, since Favorites is a list.
    internal static let rowSpelling = Font.title2

    /// A card's own pronunciation, its respelling: the only bold text on the card.
    internal static let cardRespelling = Font.title2.bold()

    /// What a card names, and what is said about a pronunciation: the tags, the names beside
    /// them, the lines under them, and the notes.
    internal static let cardContext = Font.footnote
}
