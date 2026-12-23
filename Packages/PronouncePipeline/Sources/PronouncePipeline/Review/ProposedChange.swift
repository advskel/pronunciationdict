/// A change with the question a second reviewer is asked about it (REQ-REV-10).
internal struct ProposedChange: Sendable {
    /// The change.
    internal let change: ReviewChange

    /// The question.
    internal let proposal: ReviewProposal
}
