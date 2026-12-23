/// One line a review subagent writes for the lists `order` and `say` (REQ-REV-6, REQ-REV-7).
internal struct SpellingAnswerLine: ReviewAnswerLine, Hashable {
    /// The JSON names of the fields.
    private enum CodingKeys: String, CodingKey {
        /// `add`.
        case additions = "add"

        /// `doubt`.
        case doubts = "doubt"

        /// `fix`.
        case fixes = "fix"

        /// `ipa`.
        case ipa = "ipa"

        /// `n`.
        case number = "n"

        /// `order`.
        case order = "order"

        /// `say`.
        case sounds = "say"

        /// `use`.
        case uses = "use"
    }

    /// The line's number.
    internal let number: Int

    /// The numbers of the first meanings, the one most Americans mean first.
    internal let order: [Int]

    /// The letter of the sound most Americans use, by a meaning's number.
    internal let sounds: [String: String]

    /// What is wrong about a meaning.
    internal let fixes: [ReviewFix]

    /// The meanings the line lacks.
    internal let additions: [ReviewAddition]

    /// The letters of the sounds that look wrong.
    internal let doubts: [String]

    /// The explainer of a split word's use, by the meaning's number (REQ-REV-13).
    internal let uses: [String: String]

    /// The pronunciation the reviewer expects, in the list `say`.
    internal let ipa: String?

    /// Reads an answer: only the number is always there, and `fix` is one object or a list.
    ///
    /// - Parameter decoder: The decoder.
    /// - Throws: An error for a field of another type.
    internal init(from decoder: any Decoder) throws {
        let fields = try decoder.container(keyedBy: CodingKeys.self)
        number = try fields.decode(Int.self, forKey: .number)
        order = try fields.decodeIfPresent([Int].self, forKey: .order) ?? []
        sounds = try fields.decodeIfPresent([String: String].self, forKey: .sounds) ?? [:]
        additions = try fields.decodeIfPresent([ReviewAddition].self, forKey: .additions) ?? []
        doubts = try fields.decodeIfPresent([String].self, forKey: .doubts) ?? []
        uses = try fields.decodeIfPresent([String: String].self, forKey: .uses) ?? [:]
        ipa = try fields.decodeIfPresent(String.self, forKey: .ipa)
        if let only = try? fields.decode(ReviewFix.self, forKey: .fixes) {
            fixes = [only]
        } else {
            fixes = try fields.decodeIfPresent([ReviewFix].self, forKey: .fixes) ?? []
        }
    }

    /// Makes an answer of a pronunciation alone.
    ///
    /// - Parameters:
    ///   - number: The line's number.
    ///   - ipa: The pronunciation.
    private init(number: Int, ipa: String) {
        self.number = number
        self.ipa = ipa
        order = []
        sounds = [:]
        fixes = []
        additions = []
        doubts = []
        uses = [:]
    }

    /// Reads an answer: `12|ˈlɛtəs`, a pronunciation and nothing else (REQ-REV-7), or a JSON
    /// object.
    ///
    /// - Parameter text: The line.
    /// - Returns: The answer, or nil for a line that is none.
    internal static func read(_ text: String) -> Self? {
        short(text).map { Self(number: $0.number, ipa: $0.answer) } ?? json(text)
    }
}
