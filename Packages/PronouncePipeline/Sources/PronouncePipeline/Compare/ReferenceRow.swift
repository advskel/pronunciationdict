import PronounceKit

/// One row of a reference: a headword and its sounds (REQ-EVAL-7).
internal struct ReferenceRow: Sendable {
    /// The spelling that the sounds are of.
    internal let spelling: String

    /// What tells which person or place the row is about, such as a given name, or nil when the
    /// row is about the word.
    internal let about: String?

    /// The sounds, by use.
    internal let groups: [ReferenceGroup]

    /// The spelling's search key.
    internal let key: String

    /// Every sound, in order.
    internal var sounds: [AmericanIPA] { groups.flatMap(\.sounds) }

    /// The kinds of our entries the row is compared with when its every group is about a person or
    /// a place; empty for any other row, which is compared with all.
    internal var kinds: Set<EntryKind> {
        let ofGroups = groups.map { group in Set(group.labels.flatMap(\.kinds)) }
        return ofGroups.contains([]) ? [] : ofGroups.reduce(into: []) { $0.formUnion($1) }
    }

    /// Makes a row.
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - about: What tells which person or place it is about, if anything.
    ///   - groups: The sounds, by use.
    internal init(spelling: String, about: String?, groups: [ReferenceGroup]) {
        self.spelling = spelling
        self.about = about
        self.groups = groups
        key = SpellingKeys.searchKey(spelling)
    }
}
