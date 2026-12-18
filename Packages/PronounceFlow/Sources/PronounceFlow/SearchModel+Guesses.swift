import PronounceFallback
import PronounceStore

/// Step 7's engines and REQ-SAVE-2's background ask, on the screen's state (`07` §4, §5,
/// `06` §4).
extension SearchModel {
    /// REQ-SAVE-2: asks, in the background, each available engine that did not answer the saved
    /// answer just shown; the cards change only while that result is still on screen.
    ///
    /// - Parameters:
    ///   - text: The query.
    ///   - saved: The saved answer shown.
    ///   - guesses: Steps 6 and 7.
    ///   - sources: The dictionary's sources, for the cards.
    internal func refresh(
        _ text: String,
        saved: [EngineAnswer],
        guesses: GuessLookup,
        sources: [DictionarySource]
    ) {
        let shown = latest
        guard case .cards(_, let didYouMean) = content else {
            return
        }
        refreshing = Task {
            guard await guesses.hasNewEngine(besides: saved) else {
                return
            }
            // D-269: the mark shows while the background ask runs.
            if shown == latest {
                isGuessing = true
            }
            let all = await guesses.refreshed(for: text, saved: saved)
            guard shown == latest else {
                return
            }
            isGuessing = false
            if !all.isEmpty {
                content = Self.guessContent(
                    all, builder: CardBuilder(sources: sources), didYouMean: didYouMean)
            }
        }
    }

    /// Step 7: asks the engines together, shows each answer as it comes, joined on one card in
    /// P-FB-3's order, and saves them all once every engine has answered or run out of time
    /// (REQ-FB-6, REQ-FB-8, REQ-SAVE-1, D-268 to D-270).
    ///
    /// The screen changes only while the lookup's result is on screen; the asks and the save go
    /// on when the user moves on (D-270).
    ///
    /// - Parameters:
    ///   - text: The query.
    ///   - didYouMean: Step 4's "Did you mean" words, shown above (REQ-FLOW-3).
    ///   - guesses: Steps 6 and 7.
    ///   - sources: The dictionary's sources, for the cards.
    internal func guess(
        _ text: String,
        didYouMean: [String],
        guesses: GuessLookup,
        sources: [DictionarySource]
    ) {
        let lookup = latest
        isGuessing = true
        guessing = Task {
            let builder = CardBuilder(sources: sources)
            var answers: [EngineAnswer] = []
            for await answer in guesses.stream(for: text) {
                answers = guesses.fallback.ordered(answers + [answer])
                if lookup == latest {
                    content = Self.guessContent(answers, builder: builder, didYouMean: didYouMean)
                }
            }
            await guesses.save(answers, for: text)
            if lookup == latest {
                isGuessing = false
                // D-269: nothing within the time limit is "No pronunciation found".
                content = Self.guessContent(answers, builder: builder, didYouMean: didYouMean)
            }
            if !answers.isEmpty {
                // REQ-USR-1, D-253: a query that gave a result is kept, as submitted.
                await userData.remember(text)
            }
        }
    }
}
