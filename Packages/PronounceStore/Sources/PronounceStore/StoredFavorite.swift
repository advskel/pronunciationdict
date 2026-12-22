import PronounceKit

/// One row of `favorite`: a starred card and the copy of its entries (REQ-USR-2, D-251).
public struct StoredFavorite: Sendable, Hashable {
    /// The spelling: that of the card's first entry (REQ-USR-2).
    public let spelling: String

    /// The kind of that entry.
    public let kind: EntryKind

    /// The context of that entry, or empty.
    public let context: String

    /// The IPA of the sound the card stands for (D-419); empty when migration "2" could not read
    /// the row's copy.
    public let sound: String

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
    ///   - sound: The IPA of the card's sound, or empty.
    ///   - entries: The copy of the entries.
    ///   - addedAt: When it was added.
    public init(
        spelling: String,
        kind: EntryKind,
        context: String,
        sound: String,
        entries: String,
        addedAt: String
    ) {
        self.spelling = spelling
        self.kind = kind
        self.context = context
        self.sound = sound
        self.entries = entries
        self.addedAt = addedAt
    }
}
