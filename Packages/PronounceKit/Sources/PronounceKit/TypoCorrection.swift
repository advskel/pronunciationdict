/// What step 4 finds for a submitted query: the match to correct to automatically, if P-SRCH-5
/// allows one, and the "Did you mean" words (REQ-SRCH-4).
///
/// The app's lookup and the pipeline's `gaps` both take it from `KeyMatcher.correction(of:)`,
/// so that they decide alike (D-317, D-354).
public struct TypoCorrection: Sendable, Hashable {
    /// The automatic correction, or nil when P-SRCH-5 allows none.
    public let automatic: KeyMatch?

    /// The best matches, up to P-SRCH-6, best first.
    public let didYouMean: [KeyMatch]

    /// Makes a result of step 4.
    ///
    /// - Parameters:
    ///   - automatic: The automatic correction, if any.
    ///   - didYouMean: The best matches, best first.
    public init(automatic: KeyMatch?, didYouMean: [KeyMatch]) {
        self.automatic = automatic
        self.didYouMean = didYouMean
    }
}
