/// One line the category pass is asked: a spelling or a `topic` entry whose kind nothing decides
/// (REQ-CAT-3), one line of `data/out/uncategorized.jsonl`.
internal struct CategoryQuestion: Codable, Hashable, Sendable {
    /// The list it is asked in.
    internal enum List: String, Codable, Sendable, CaseIterable {
        /// Spellings, each asked what it names.
        case spellings = "spellings"

        /// `topic` entries, each asked its kind.
        case topicEntries = "topics"
    }

    /// The list.
    internal let list: List

    /// The merge key of the spelling.
    internal let key: String

    /// The spelling, as the dictionary has it.
    internal let spelling: String

    /// The context of a `topic` entry; empty for a spelling.
    internal let context: String

    /// The pronunciations the spelling has, each sound once, the first the one it is best known
    /// by; for a `topic` entry, its first.
    internal let sounds: [String]

    /// What the dictionary says already: for a spelling its other entries, each as its kind, its
    /// context, and its detail; for a `topic` entry its detail, if any.
    internal let known: [String]

    /// The popularity of the spelling (P-SRCH-7), which orders the questions.
    internal let popularity: Int
}
