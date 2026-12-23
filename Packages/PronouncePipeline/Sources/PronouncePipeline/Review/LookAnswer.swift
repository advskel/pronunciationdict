/// An accepted answer of the review's list `looks`, one line of `data/review/looks-<n>.jsonl`
/// (REQ-REV-10).
internal struct LookAnswer: Codable, Hashable, Sendable {
    /// The JSON names of the fields.
    private enum CodingKeys: String, CodingKey {
        /// `id`.
        case identity = "id"

        /// `agreed`.
        case isAgreed = "agreed"

        /// `list`.
        case list = "list"

        /// `spelling`.
        case spelling = "spelling"
    }

    /// The change's `identity`.
    internal let identity: String

    /// The list whose answer proposed it.
    internal let list: String

    /// The spelling.
    internal let spelling: String

    /// Whether the second reviewer picked the version proposed.
    internal let isAgreed: Bool
}
