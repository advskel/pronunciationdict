import PronounceKit

/// What a submitted lookup gives (`07` §1): the entries of the step that answered, the
/// correction line if a step corrected the query, and the "Did you mean" words of step 4.
internal struct LookupOutcome: Sendable, Hashable {
    /// The entries; none when no step answered (REQ-UI-23).
    internal let entries: [Entry]

    /// The correction line, when step 2's second try or step 4 corrected the query.
    internal let correction: SearchCorrection?

    /// Step 4's best matches when it did not correct automatically, up to P-SRCH-6
    /// (REQ-FLOW-3).
    internal let didYouMean: [String]
}
