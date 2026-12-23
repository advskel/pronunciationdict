import PronounceKit

/// What orders entries whose kinds have one place among their spelling's: the kind (P-ENT-1), the
/// merge key, a spelling in small letters before one with a capital, the spelling, and the
/// context, text in code-point order (REQ-IDX-3, D-114, D-429).
///
/// The merge key comes before the capitals so that this is one order for all entries: *start*
/// before START, and both before *stark*. Spellings count as the same only when their scalars
/// are, so text that Swift's `==` would call equal has an order too (R1-47).
internal struct EntryPlace: Sendable {
    /// The kind.
    private let kind: EntryKind

    /// The spelling's merge key (REQ-KEY-4).
    private let mergeKey: String

    /// Whether the spelling has a capital.
    private let hasCapital: Bool

    /// The spelling.
    private let spelling: String

    /// The context.
    private let context: String

    /// Makes the place of an entry.
    ///
    /// - Parameter entry: The entry.
    internal init(_ entry: Entry) {
        self.init(entry, mergeKey: SpellingKeys.mergeKey(entry.spelling))
    }

    /// Makes the place of an entry of the merge, whose merge key is known.
    ///
    /// - Parameter draft: The entry.
    internal init(_ draft: EntryDraft) {
        self.init(draft.entry, mergeKey: draft.entryID.mergeKey)
    }

    /// Makes a place.
    ///
    /// - Parameters:
    ///   - entry: The entry.
    ///   - mergeKey: Its spelling's merge key.
    private init(_ entry: Entry, mergeKey: String) {
        kind = entry.kind
        self.mergeKey = mergeKey
        hasCapital = SpellingForm.hasCapital(entry.spelling)
        spelling = entry.spelling
        context = entry.context
    }

    /// Whether another place is of the same kind and spelling.
    ///
    /// - Parameter other: The other.
    /// - Returns: True when it is.
    internal func hasSameSpelling(as other: Self) -> Bool {
        kind == other.kind && ExactText(spelling) == ExactText(other.spelling)
    }

    /// Whether this place comes before another.
    ///
    /// - Parameter other: The other.
    /// - Returns: True when it does.
    internal func precedes(_ other: Self) -> Bool {
        if kind != other.kind {
            return kind < other.kind
        }
        if ExactText(mergeKey) != ExactText(other.mergeKey) {
            return mergeKey.precedesInCodePoints(other.mergeKey)
        }
        if hasCapital != other.hasCapital {
            // D-429: what a search in small letters most likely means.
            return other.hasCapital
        }
        if ExactText(spelling) != ExactText(other.spelling) {
            return spelling.precedesInCodePoints(other.spelling)
        }
        return context.precedesInCodePoints(other.context)
    }
}
