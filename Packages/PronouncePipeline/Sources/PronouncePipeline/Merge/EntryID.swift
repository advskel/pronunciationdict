import PronounceKit

/// What makes records one entry: the same merge key, kind, and context (REQ-MRG-1, D-114).
internal struct EntryID: Sendable, Hashable {
    /// The merge key of the spelling (REQ-KEY-4).
    internal let mergeKey: String

    /// The kind.
    internal let kind: EntryKind

    /// The context, as exact text.
    internal let context: String
}
