import PronounceKit

/// What orders entries whose kinds have one place among their spelling's: the kind (P-ENT-1), the
/// spelling, one in small letters before one with a capital, and the context, text in code-point
/// order (REQ-IDX-3, D-114, D-429).
///
/// The capitals count only among the spellings of one merge key, whose first in code-point order
/// places them all: *start* comes before START, and both where START alone would stand. So this
/// is one order for all entries, and other spellings keep the order of their text. Spellings
/// count as the same only when their scalars are, so text that Swift's `==` would call equal
/// has an order too (R1-47).
internal struct EntryPlace: Sendable {
    /// The entries that stand together: those of one kind and one merge key.
    private struct Group: Hashable {
        /// The kind.
        let kind: EntryKind

        /// The spelling's merge key (REQ-KEY-4).
        let mergeKey: ExactText
    }

    /// The kind.
    private let kind: EntryKind

    /// The first spelling, in code-point order, of the kind and the merge key.
    private let leader: String

    /// Whether the spelling has a capital.
    private let hasCapital: Bool

    /// The spelling.
    private let spelling: String

    /// The context.
    private let context: String

    /// Makes a place.
    ///
    /// - Parameters:
    ///   - entry: The entry.
    ///   - leader: The first spelling of its kind and merge key.
    private init(_ entry: Entry, leader: String) {
        kind = entry.kind
        self.leader = leader
        hasCapital = SpellingForm.hasCapital(entry.spelling)
        spelling = entry.spelling
        context = entry.context
    }

    /// The places of entries among each other.
    ///
    /// - Parameter drafts: The entries.
    /// - Returns: The place of each, in the order given.
    internal static func places(of drafts: [EntryDraft]) -> [Self] {
        let groups = drafts.map { draft in
            Group(kind: draft.entry.kind, mergeKey: ExactText(draft.entryID.mergeKey))
        }
        var leaders: [Group: String] = [:]
        for (group, draft) in zip(groups, drafts) {
            let own = draft.entry.spelling
            if leaders[group].map(own.precedesInCodePoints) ?? true {
                leaders[group] = own
            }
        }
        return zip(groups, drafts).map { group, draft in
            Self(draft.entry, leader: leaders[group] ?? draft.entry.spelling)
        }
    }

    /// Entries in the order of their places.
    ///
    /// - Parameter drafts: The entries.
    /// - Returns: The entries in order.
    internal static func inOrder(_ drafts: [EntryDraft]) -> [EntryDraft] {
        zip(drafts, places(of: drafts)).sorted { $0.1.precedes($1.1) }.map(\.0)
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
        if ExactText(leader) != ExactText(other.leader) {
            return leader.precedesInCodePoints(other.leader)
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
