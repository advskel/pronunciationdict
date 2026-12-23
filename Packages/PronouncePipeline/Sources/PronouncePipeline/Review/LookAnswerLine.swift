/// One line a second reviewer writes for the list `looks` (REQ-REV-10).
internal struct LookAnswerLine: ReviewAnswerLine, Hashable {
    /// The JSON names of the fields.
    private enum CodingKeys: String, CodingKey {
        /// `n`.
        case number = "n"

        /// `pick`.
        case pick = "pick"
    }

    /// The line's number.
    internal let number: Int

    /// The number of the better version, or 0 for neither.
    internal let pick: Int
}
