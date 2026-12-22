import PronounceStore

@testable import PronounceFlow

/// The lookup as the app runs it when no model answers: steps 1 to 4, then step 5 (D-308).
extension Lookup {
    /// Steps 1 to 4, then step 5 when they give no entry.
    ///
    /// - Parameters:
    ///   - query: What the user submitted.
    ///   - correcting: False after "Search instead".
    ///   - turnedDown: The texts left out of "Did you mean".
    /// - Returns: What the lookup gives, with step 5's entry when it built one.
    /// - Throws: `DictionaryReadError` when the dictionary cannot be read.
    internal func throughStep5(for query: String, correcting: Bool, turnedDown: Set<String>)
        async throws(DictionaryReadError) -> LookupOutcome
    {
        let outcome = try await outcome(
            for: query, correcting: correcting, turnedDown: turnedDown)
        guard outcome.entries.isEmpty, let composed = try await composed(for: query) else {
            return outcome
        }
        return LookupOutcome(
            entries: [composed],
            typed: query,
            correction: nil,
            didYouMean: outcome.didYouMean
        )
    }
}
