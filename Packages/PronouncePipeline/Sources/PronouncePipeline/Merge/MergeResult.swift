import PronounceStore

/// What the merge makes: the entries with their places and keys, and the search-key rows, as
/// the dictionary writer takes them (`04` §3, `05` §4, §5), and what the report says of it.
internal struct MergeResult: Sendable, Hashable {
    /// The entries, in `sort` order (REQ-IDX-3).
    internal let entries: [IndexedEntry]

    /// One row for each distinct key, in key order (REQ-DB-5).
    internal let searchKeys: [SearchKeyRow]

    /// How many original-language pronunciations were left out because their entry has no
    /// American pronunciation (A-8, D-150).
    internal var originalsLeftOut = 0

    /// What each row of the drop list removed (REQ-MRG-10, REQ-OUT-2).
    internal var dropped: [DroppedPronunciation] = []

    /// How many entries are words in capitals only that stand apart from the small-letter word
    /// (D-189).
    internal var capitalsApart = 0

    /// How many entries are accented spellings that stand apart from the plain one (D-227).
    internal var accentsApart = 0

    /// How many AI place answers were left out because a place record from another source has
    /// their context (D-352).
    internal var generatedPlacesLeftOut = 0
}
