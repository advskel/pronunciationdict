/// A list of the AI review (REQ-REV-1).
internal enum ReviewList: String, Sendable, CaseIterable {
    /// Words, each asked which of its sounds go with which use.
    case wordSenses = "senses"
}
