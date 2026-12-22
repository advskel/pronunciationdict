import PronounceKit

/// What the list an AI answer was made for says of its spelling (REQ-CAT-1).
internal struct ListCategory: Hashable, Sendable {
    /// The kind.
    internal let kind: EntryKind

    /// The list's own description, such as Wikidata's of a brand, if any.
    internal let detail: String?
}
