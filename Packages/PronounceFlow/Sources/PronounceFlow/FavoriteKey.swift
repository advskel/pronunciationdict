import PronounceKit

/// What names a favorite: a spelling, a kind, and a context, as `favorite` keeps them once each
/// (REQ-USR-2).
public struct FavoriteKey: Sendable, Hashable {
    /// The spelling.
    public let spelling: String

    /// The kind.
    public let kind: EntryKind

    /// The context, empty for a `word` or `name`.
    public let context: String

    /// Makes a key.
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - kind: The kind.
    ///   - context: The context.
    public init(spelling: String, kind: EntryKind, context: String) {
        self.spelling = spelling
        self.kind = kind
        self.context = context
    }

    /// The key of a card: its one entry's, or for a card a word and a name share, the name's
    /// (D-251); nil for a card that shows no entry.
    ///
    /// - Parameter card: The card.
    public init?(card: EntryCard) {
        guard let entry = card.entries.last else {
            return nil
        }
        self.init(spelling: entry.spelling, kind: entry.kind, context: entry.context)
    }
}
