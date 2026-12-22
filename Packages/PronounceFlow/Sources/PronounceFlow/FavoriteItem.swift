/// One row of Favorites: what names it, and the card made from its copy (REQ-UI-17, D-251).
public struct FavoriteItem: Sendable, Hashable {
    /// What names it.
    public let key: FavoriteKey

    /// The card of its copy, which shows its first pronunciation; nil when the copy cannot be
    /// read, so that the row shows only its spelling, kind, and context (R3-7).
    public let card: EntryCard?

    /// The spelling the row shows and a tap looks up: its card's, else its key's.
    public var spelling: String { card?.spelling ?? key.spelling }

    /// Makes a row.
    ///
    /// - Parameters:
    ///   - key: What names it.
    ///   - card: The card of its copy, or nil.
    public init(key: FavoriteKey, card: EntryCard?) {
        self.key = key
        self.card = card
    }

    /// Whether a card's star is on because of this favorite (REQ-USR-2, D-397): its copy has the
    /// card's spelling and sound, whatever the kinds and contexts of either.
    ///
    /// - Parameter card: The card.
    /// - Returns: True when it has; for a favorite whose copy cannot be read, or has no American
    ///   English pronunciation, true when its row is the card's.
    internal func stars(_ card: EntryCard) -> Bool {
        guard let sound = self.card?.sound else {
            return key == FavoriteKey(card: card)
        }
        return card.sound.map(sound.matches) ?? false
    }
}
