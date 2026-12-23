/// One line a searching subagent writes for the list `search` (REQ-REV-9).
internal struct SearchAnswerLine: ReviewAnswerLine, Hashable {
    /// The JSON names of the fields.
    private enum CodingKeys: String, CodingKey {
        /// `by`.
        case page = "by"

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

    /// The address of the page that settles it.
    internal let page: String?
}
