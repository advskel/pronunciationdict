/// An accepted answer of the review's list `senses`, one line of `data/review/senses-<n>.jsonl`
/// (REQ-REV-3).
internal struct SenseAnswer: Codable, Hashable, Sendable {
    /// The word, as the dictionary spelled it.
    internal let spelling: String

    /// The groups; none for a word that stays one entry.
    internal let groups: [SenseGroup]
}
