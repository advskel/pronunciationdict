import PronounceKit

/// What a submitted lookup gives (`07` §1): the entries of the step that answered, the
/// correction line if a step corrected the query, and the "Did you mean" words of step 4.
internal struct LookupOutcome: Sendable, Hashable {
    /// The entries, in `sort` order; none when no step answered (REQ-UI-23).
    internal let entries: [Entry]

    /// The text whose spelling places the cards (REQ-FLOW-4, REQ-UI-9): the query, or what it
    /// was corrected to.
    internal let text: String

    /// The correction line, when step 2's second try or step 4 corrected the query.
    internal let correction: SearchCorrection?

    /// Step 4's best matches when it did not correct automatically, up to P-SRCH-6
    /// (REQ-FLOW-3).
    internal let didYouMean: [String]

    /// Makes an outcome, whose cards are placed by the correction's text, or by the query when
    /// nothing was corrected.
    ///
    /// - Parameters:
    ///   - entries: The entries, in `sort` order.
    ///   - typed: The query as typed.
    ///   - correction: The correction line, or nil.
    ///   - didYouMean: The "Did you mean" words.
    internal init(
        entries: [Entry], typed: String, correction: SearchCorrection?, didYouMean: [String]
    ) {
        self.entries = entries
        self.text = correction?.shown ?? typed
        self.correction = correction
        self.didYouMean = didYouMean
    }
}
