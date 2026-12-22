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

    /// The key of an entry.
    ///
    /// - Parameter entry: The entry.
    internal init(entry: Entry) {
        self.init(spelling: entry.spelling, kind: entry.kind, context: entry.context)
    }

    /// The key of a card: its first entry's (REQ-USR-2); nil for a card that shows no entry.
    ///
    /// - Parameter card: The card.
    public init?(card: EntryCard) {
        guard let entry = card.entries.first else {
            return nil
        }
        self.init(entry: entry)
    }
}
