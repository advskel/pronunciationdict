import PronounceKit

/// What names a favorite: a spelling, a kind, a context, and a sound, as `favorite` keeps them once
/// each (REQ-USR-2, D-419).
public struct FavoriteKey: Sendable, Hashable {
    /// The spelling.
    public let spelling: String

    /// The kind.
    public let kind: EntryKind

    /// The context, or empty for an entry without one.
    public let context: String

    /// The IPA of the card's first pronunciation, so that each card of a word said several ways
    /// has a row of its own (D-419); empty for a row of an earlier version whose copy cannot be
    /// read.
    public let sound: String

    /// Makes a key.
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - kind: The kind.
    ///   - context: The context.
    ///   - sound: The IPA of the card's first pronunciation, or empty when it is not known.
    public init(spelling: String, kind: EntryKind, context: String, sound: String) {
        self.spelling = spelling
        self.kind = kind
        self.context = context
        self.sound = sound
    }

    /// The key of a card: its first entry's names, and its sound (REQ-USR-2, D-419); nil for a
    /// card that shows no entry.
    ///
    /// - Parameter card: The card.
    public init?(card: EntryCard) {
        guard let entry = card.entries.first else {
            return nil
        }
        self.init(
            spelling: entry.spelling,
            kind: entry.kind,
            context: entry.context,
            sound: card.pronunciations.first?.ipa ?? ""
        )
    }

    /// Whether a card would be kept under this key (REQ-USR-2).
    ///
    /// A key without a sound, which migration "2" gives a row whose copy cannot be read, is that
    /// of every card with its spelling, kind, and context.
    ///
    /// - Parameter card: The card.
    /// - Returns: True when it would.
    internal func isKey(of card: EntryCard) -> Bool {
        guard let other = Self(card: card) else {
            return false
        }
        return spelling == other.spelling && kind == other.kind && context == other.context
            && (sound.isEmpty || sound == other.sound)
    }
}
