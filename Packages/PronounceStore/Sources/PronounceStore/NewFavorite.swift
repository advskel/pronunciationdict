import Foundation
import PronounceKit

/// A starred card to keep, with the copy of its entries (REQ-USR-2, D-251).
public struct NewFavorite: Sendable {
    /// The spelling: that of the card's first entry (REQ-USR-2).
    public let spelling: String

    /// The kind of that entry.
    public let kind: EntryKind

    /// The context of that entry, or empty.
    public let context: String

    /// The IPA of the sound the card stands for (D-419).
    public let sound: String

    /// The copy of the card's entries, as `EntryCopy` writes it.
    public let entries: String

    /// When it was added.
    public let date: Date

    /// Makes a favorite to keep.
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - kind: The kind.
    ///   - context: The context.
    ///   - sound: The IPA of the card's sound.
    ///   - entries: The copy of the entries.
    ///   - date: When it was added.
    public init(
        spelling: String,
        kind: EntryKind,
        context: String,
        sound: String,
        entries: String,
        date: Date
    ) {
        self.spelling = spelling
        self.kind = kind
        self.context = context
        self.sound = sound
        self.entries = entries
        self.date = date
    }
}
