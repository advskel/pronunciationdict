/// One line as the category pass writes it (`data/categories/INSTRUCTIONS.md`): the number of the
/// line it answers, and a spelling's meanings or a topic's kind.
internal struct CategoryAnswerLine: Decodable, Hashable, Sendable {
    /// One meaning of a spelling.
    internal struct Meaning: Decodable, Hashable, Sendable {
        /// The kind's code.
        internal let kind: String

        /// The description, if any.
        internal let detail: String?

        /// The series, for `fiction`.
        internal let series: String?

        /// The number of the line's sound the meaning has; the first when absent.
        internal let sound: Int?

        /// The spelling with this meaning's capitals, when they differ from the line's.
        internal let spelling: String?
    }

    /// The JSON names of the fields.
    private enum CodingKeys: String, CodingKey {
        /// `kind`.
        case kind = "kind"

        /// `meanings`.
        case meanings = "meanings"

        /// `n`.
        case number = "n"

        /// `series`.
        case series = "series"

        /// `spelling`.
        case spelling = "spelling"
    }

    /// The number of the line it answers.
    internal let number: Int

    /// The spelling with its right capitals; for a topic, only when they are not its title's.
    internal let spelling: String?

    /// What the spelling names, the main thing first; none for a topic.
    internal let meanings: [Meaning]

    /// A topic's kind; nil for a spelling.
    internal let kind: String?

    /// A fictional topic's series.
    internal let series: String?

    /// Decodes a line; one without meanings has none.
    ///
    /// - Parameter decoder: The decoder.
    /// - Throws: `DecodingError` when the number is missing or a field has the wrong shape.
    internal init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        number = try container.decode(Int.self, forKey: .number)
        spelling = try container.decodeIfPresent(String.self, forKey: .spelling)
        meanings = try container.decodeIfPresent([Meaning].self, forKey: .meanings) ?? []
        kind = try container.decodeIfPresent(String.self, forKey: .kind)
        series = try container.decodeIfPresent(String.self, forKey: .series)
    }
}
