import PronounceStore

/// How a lookup's answer is shown, kept, and followed by a guess (REQ-UI-8, REQ-USR-1,
/// REQ-SAVE-2, D-269).
extension SearchModel {
    /// Shows a lookup's answer, then asks the engines when step 7 is still to run, refreshes a
    /// saved answer, and keeps a query that gave a result.
    ///
    /// - Parameters:
    ///   - result: What the lookup gives the screen, with step 6's saved answer when it gave
    ///     it.
    ///   - text: The text looked up.
    ///   - steps: Steps 6 and 7.
    ///   - sources: The dictionary's sources, for the cards.
    ///   - submission: When the query was submitted (D-276).
    internal func show(
        _ result: (content: SearchContent, saved: SavedAnswer?),
        for text: String,
        steps: GuessLookup,
        sources: [DictionarySource],
        submission: Submission
    ) async {
        let answer = result.content
        content = answer
        noteAnswer()
        if case .guessing(let didYouMean) = answer {
            // The screen shows each answer as it comes; the submit ends with the last.
            await guess(
                text,
                didYouMean: didYouMean,
                steps: steps,
                sources: sources,
                submission: submission
            )
            return
        }
        if let saved = result.saved {
            refresh(
                text,
                saved: saved,
                steps: steps,
                sources: sources,
                submission: submission
            )
        }
        if answer.givesResult {
            // REQ-USR-1, D-253: a query that gave a result is kept, as submitted.
            await userData.remember(text, submitted: submission)
        }
    }
}
