import PronounceStore

/// What the merge makes: the entries with their places and keys, and the search-key rows, as
/// the dictionary writer takes them (`04` §3, `05` §4, §5).
internal struct MergeResult: Sendable, Hashable {
    /// The entries, in `sort` order (REQ-IDX-3).
    internal let entries: [IndexedEntry]

    /// One row for each distinct key, in key order (REQ-DB-5).
    internal let searchKeys: [SearchKeyRow]

    /// How many original-language pronunciations were left out because their entry has no
    /// American pronunciation (A-8, D-150).
    internal var originalsLeftOut = 0
}
