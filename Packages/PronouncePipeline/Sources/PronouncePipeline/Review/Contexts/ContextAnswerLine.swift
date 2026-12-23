/// One line a review subagent writes for the list `contexts` (REQ-REV-9).
internal struct ContextAnswerLine: ReviewAnswerLine, Hashable {
    /// The JSON names of the fields.
    private enum CodingKeys: String, CodingKey {
        /// `by`.
        case piece = "by"

        /// `is`.
        case judgment = "is"

        /// `n`.
        case number = "n"

        /// `to`.
        case correction = "to"
    }

    /// The line's number.
    internal let number: Int

    /// What it says of the description.
    internal let judgment: DescriptionJudgment

    /// The right description, for one that is wrong.
    internal let correction: String?

    /// The number of the evidence that settles it.
    internal let piece: Int?
}
