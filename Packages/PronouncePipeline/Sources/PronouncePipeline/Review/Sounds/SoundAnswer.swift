/// An accepted answer of the review's list `sounds`, one line of `data/review/sounds-<n>.jsonl`
/// (REQ-REV-15).
internal struct SoundAnswer: Codable, Hashable, Sendable {
    /// The JSON names of the fields.
    private enum CodingKeys: String, CodingKey {
        /// `id`.
        case identity = "id"

        /// `own`.
        case own = "own"

        /// `right`.
        case right = "right"

        /// `spelling`.
        case spelling = "spelling"
    }

    /// The question's `identity`.
    internal let identity: String

    /// The spelling.
    internal let spelling: String

    /// The pronunciations of the line that are right, the more usual first.
    internal let right: [String]

    /// The second reviewer's own, where none of the line's is right and the reviewer knows it.
    internal let own: String?
}
