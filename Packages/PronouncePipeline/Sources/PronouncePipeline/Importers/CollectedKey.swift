import PronounceKit

/// What makes one record of a source: a spelling and a kind.
internal struct CollectedKey: Hashable {
    /// The spelling.
    internal let spelling: String

    /// The kind.
    internal let kind: EntryKind
}
