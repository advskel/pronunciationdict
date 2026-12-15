import PronounceKit

/// How many articles used one infobox, and the kind it gave them, for the report (D-167).
internal struct InfoboxTally: Sendable, Hashable {
    /// The number of articles whose first infobox it was.
    internal var count: Int

    /// The kind it gave (table 3.2).
    internal let kind: EntryKind
}
