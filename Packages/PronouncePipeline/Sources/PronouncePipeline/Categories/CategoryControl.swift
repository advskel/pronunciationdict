import PronounceKit

/// A line whose kind is certain, to hide in a category chunk (REQ-CAT-6), one line of
/// `data/out/category-controls.jsonl`, and any line of a waiting chunk.
internal struct CategoryControl: Codable, Hashable, Sendable {
    /// The JSON names of the fields.
    private enum CodingKeys: String, CodingKey {
        /// `expected`.
        case expected = "expected"

        /// `is_word`.
        case isWord = "is_word"

        /// `question`.
        case question = "question"
    }

    /// The question, which says nothing of the kind.
    internal let question: CategoryQuestion

    /// The code of the kind a right answer has; nil for a line that is really asked.
    internal let expected: String?

    /// Whether it is an ordinary word, whose main meaning must be `word`; of any other line, any
    /// meaning may have the kind.
    internal let isWord: Bool

    /// Makes a line that is really asked.
    ///
    /// - Parameter question: The question.
    internal init(asking question: CategoryQuestion) {
        self.question = question
        expected = nil
        isWord = false
    }

    /// Makes a hidden line.
    ///
    /// - Parameters:
    ///   - question: The question.
    ///   - expected: The kind it has.
    internal init(question: CategoryQuestion, expected: EntryKind) {
        self.question = question
        self.expected = expected.code
        isWord = expected == .word
    }
}
