import PronounceKit

/// An accepted answer of the category pass for one `topic` entry (REQ-CAT-2), one line of
/// `data/categories/topics-<n>.jsonl`.
internal struct TopicCategory: Codable, Hashable, Sendable {
    /// The JSON names of the fields.
    private enum CodingKeys: String, CodingKey {
        /// `context`.
        case context = "context"

        /// `kind`, a kind's code.
        case kindCode = "kind"

        /// `series`.
        case series = "series"

        /// `spelling`.
        case spelling = "spelling"

        /// `written`.
        case written = "written"
    }

    /// The entry's spelling.
    internal let spelling: String

    /// The entry's context.
    internal let context: String

    /// The kind's code (P-ENT-1).
    internal let kindCode: String

    /// The series a `fiction` entry comes from.
    internal let series: String?

    /// The spelling as it stands inside a sentence, when its capitals are not the title's.
    internal let written: String?

    /// The kind; `word` for a code that names none, which a checked answer never has.
    internal var kind: EntryKind { EntryKind(code: kindCode) ?? .word }

    /// What names the entry it answers.
    internal var topic: TopicID { TopicID(spelling: spelling, context: context) }

    /// Makes an answer.
    ///
    /// - Parameters:
    ///   - spelling: The entry's spelling.
    ///   - context: The entry's context.
    ///   - kind: The kind.
    ///   - series: The series, for `fiction`.
    ///   - written: The spelling inside a sentence, when it differs.
    internal init(
        spelling: String, context: String, kind: EntryKind, series: String?, written: String?
    ) {
        self.spelling = spelling
        self.context = context
        kindCode = kind.code
        self.series = series
        self.written = written
    }
}
