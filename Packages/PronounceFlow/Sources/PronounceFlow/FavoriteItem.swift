/// One row of Favorites: what names it, and the card made from its copy (REQ-UI-17, D-251).
public struct FavoriteItem: Sendable, Hashable {
    /// What names it.
    public let key: FavoriteKey

    /// The card of its copy, which shows its first pronunciation; nil when the copy cannot be
    /// read, so that the row shows only its spelling, kind, and context (R3-7).
    public let card: EntryCard?

    /// Makes a row.
    ///
    /// - Parameters:
    ///   - key: What names it.
    ///   - card: The card of its copy, or nil.
    public init(key: FavoriteKey, card: EntryCard?) {
        self.key = key
        self.card = card
    }
}
