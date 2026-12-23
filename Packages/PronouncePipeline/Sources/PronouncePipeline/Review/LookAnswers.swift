/// What the second reviewers said of the proposed changes (REQ-REV-10).
internal struct LookAnswers: Sendable {
    /// No answers.
    internal static let empty = Self(agreed: [:])

    /// Whether the second reviewer picked the proposed version, by the proposal's `id`.
    private let agreed: [String: Bool]

    /// Holds the answers.
    ///
    /// - Parameter agreed: Whether the proposed version was picked, by the proposal's `id`.
    internal init(agreed: [String: Bool]) {
        self.agreed = agreed
    }

    /// Whether a proposal was agreed to.
    ///
    /// - Parameter proposal: The proposal.
    /// - Returns: True when the second reviewer picked it, false when not, nil when nobody was
    ///   asked yet.
    internal func agrees(to proposal: ReviewProposal) -> Bool? {
        agreed[proposal.id]
    }
}
