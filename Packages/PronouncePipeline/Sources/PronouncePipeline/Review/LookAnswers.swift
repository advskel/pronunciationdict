/// What the second reviewers said of the proposed changes (REQ-REV-10).
internal struct LookAnswers: Sendable {
    /// No answers.
    internal static let empty = Self(agreed: [:])

    /// Whether the second reviewer picked the proposed version, by the proposal's `identity`.
    private let agreed: [String: Bool]

    /// Holds the answers.
    ///
    /// - Parameter agreed: Whether the proposed version was picked, by the proposal's `identity`.
    internal init(agreed: [String: Bool]) {
        self.agreed = agreed
    }

    /// What the second reviewer said of a proposal.
    ///
    /// - Parameter proposal: The proposal.
    /// - Returns: The verdict.
    internal func verdict(on proposal: ReviewProposal) -> LookVerdict {
        switch agreed[proposal.identity] {
        case .none:
            .notAsked

        case .some(true):
            .agreed

        case .some(false):
            .refused
        }
    }
}
