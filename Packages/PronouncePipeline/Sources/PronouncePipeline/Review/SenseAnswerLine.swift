/// One line a review subagent writes for the list `senses` (REQ-REV-3).
internal struct SenseAnswerLine: Decodable, Hashable, Sendable {
    /// The JSON names of the fields.
    private enum CodingKeys: String, CodingKey {
        /// `groups`.
        case groups = "groups"

        /// `n`.
        case number = "n"
    }

    /// The line's number.
    internal let number: Int

    /// The groups, the one most people mean first; none for a word whose sounds are variants.
    internal let groups: [SenseGroupLine]
}
