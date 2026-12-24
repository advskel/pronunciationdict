import PronounceKit

/// The spelling and the sound a card stands for, which a star follows whatever the kinds and
/// contexts of either card (REQ-USR-2, D-397).
public struct CardSound: Sendable, Hashable {
    /// The spelling's merge key (REQ-KEY-4).
    private let spelling: String

    /// Every form of the sound its entries give.
    private let forms: [AmericanIPA]

    /// The sound of the card of some entries: that of the first one's first American English
    /// pronunciation (REQ-UI-9).
    ///
    /// - Parameter entries: The card's entries, each with only the pronunciations the card
    ///   shows; nil comes of entries without an American English pronunciation.
    internal init?(entries: [Entry]) {
        let all = entries.flatMap(\.pronunciations).compactMap(\.americanIPA)
        guard let first = entries.first, let own = all.first else {
            return nil
        }
        let keys = SameSoundKey.readingKeys(of: all)
        spelling = SpellingKeys.mergeKey(first.spelling)
        forms = all.filter { keys[$0] == keys[own] }
    }

    /// Whether two cards stand for the same spelling and sound: some form of one counts as the
    /// same as some form of the other, directly or through the forms of both (D-215, D-464).
    ///
    /// - Parameter other: The other card's sound.
    /// - Returns: True when a star on one is a star on the other.
    internal func matches(_ other: Self) -> Bool {
        guard spelling == other.spelling, let mine = forms.first, let theirs = other.forms.first
        else {
            return false
        }
        let keys = SameSoundKey.readingKeys(of: forms + other.forms)
        return keys[mine] == keys[theirs]
    }
}
