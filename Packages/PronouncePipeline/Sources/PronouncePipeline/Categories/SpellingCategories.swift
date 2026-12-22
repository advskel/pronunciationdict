/// An accepted answer of the category pass for one spelling: what it names, the main thing first
/// (REQ-CAT-2), one line of `data/categories/spellings-<n>.jsonl`.
internal struct SpellingCategories: Codable, Hashable, Sendable {
    /// The merge key of the spelling (REQ-KEY-4).
    internal let key: String

    /// The spelling with its right capitals.
    internal let spelling: String

    /// What it names, one to four meanings, the main one first.
    internal let meanings: [CategoryMeaning]
}
