import PronounceKit

/// One row of `favorite`: a starred card and the copy of its entries (REQ-USR-2, D-251).
public struct StoredFavorite: Sendable, Hashable {
    /// The spelling, of the name for a card a word and a name share.
    public let spelling: String

    /// The kind, `name` for a card a word and a name share.
    public let kind: EntryKind

    /// The context, empty for a `word` or `name`.
    public let context: String

    /// The copy of the card's entries, as `EntryCopy` writes it.
    public let entries: String

    /// When it was added, in ISO 8601 UTC (REQ-USR-4).
    public let addedAt: String

    /// Makes a row.
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - kind: The kind.
    ///   - context: The context.
    ///   - entries: The copy of the entries.
    ///   - addedAt: When it was added.
    public init(
        spelling: String, kind: EntryKind, context: String, entries: String, addedAt: String
    ) {
        self.spelling = spelling
        self.kind = kind
        self.context = context
        self.entries = entries
        self.addedAt = addedAt
    }
}
