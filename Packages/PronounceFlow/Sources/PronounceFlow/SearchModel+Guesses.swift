import PronounceFallback
import PronounceKit
import PronounceStore

/// Step 7's engines and REQ-SAVE-2's background ask, on the screen's state (`07` §4, §5,
/// `06` §4).
extension SearchModel {
    /// REQ-SAVE-2: asks, in the background, each available engine that was not asked for the
    /// saved answer just shown; the cards change only while that result is still on screen.
    ///
    /// A second submit of the query while the ask runs joins it: no engine is asked twice
    /// (D-284). What the ask adds is not saved once Clear History ran after the query was
    /// submitted (D-276).
    ///
    /// - Parameters:
    ///   - text: The query.
    ///   - saved: The saved answer shown.
    ///   - steps: Steps 6 and 7.
    ///   - sources: The dictionary's sources, for the cards.
    ///   - submission: When the query was submitted.
    internal func refresh(
        _ text: String,
        saved: SavedAnswer,
        steps: GuessLookup,
        sources: [DictionarySource],
        submission: Submission
    ) {
        guard case .cards(_, let didYouMean) = content else {
            return
        }
        let key = SpellingKeys.searchKey(text)
        if let joined = refreshes[key] {
            // D-284: the ask under way now shows in this result.
            refreshes[key] = RunningRefresh(
                lookup: latest, didYouMean: didYouMean, isAsking: joined.isAsking)
            isGuessing = joined.isAsking
            return
        }
        refreshes[key] = RunningRefresh(lookup: latest, didYouMean: didYouMean)
        refreshing = Task {
            guard await steps.hasNewEngine(besides: saved) else {
                refreshes[key] = nil
                return
            }
            // D-269: the mark shows while the background ask runs, only on its own result.
            refreshes[key]?.isAsking = true
            if refreshes[key]?.lookup == latest {
                isGuessing = true
            }
            let asked = await steps.asking(text, beyond: saved)
            if let asked, userData.keepsAnswers(of: submission) {
                // D-284: also an engine that gave nothing is kept as asked.
                await steps.save(asked.answers, asked: asked.asked, for: text)
            }
            // No wait from here to the cards: a submit that joins sees the ask or its end.
            guard let ended = refreshes.removeValue(forKey: key), ended.lookup == latest else {
                return
            }
            isGuessing = false
            if let asked, asked.answers != saved.answers {
                let builder = CardBuilder(sources: sources)
                await show(
                    Self.guessContent(
                        asked.answers, builder: builder, didYouMean: ended.didYouMean))
            }
        }
    }

    /// Step 7: asks the engines together, shows each answer as it comes, joined on one card in
    /// P-FB-3's order, and saves them all once every engine has answered or run out of time
    /// (REQ-FB-6, REQ-FB-8, REQ-SAVE-1, D-268 to D-270).
    ///
    /// The screen changes only while the lookup's result is on screen; the asks and the save go
    /// on when the user moves on (D-270). A submit of a query whose asks are still under way
    /// joins them: no engine is asked twice (D-284).
    ///
    /// - Parameters:
    ///   - text: The query.
    ///   - didYouMean: Step 4's "Did you mean" words, shown above (REQ-FLOW-3).
    ///   - steps: Steps 6 and 7.
    ///   - sources: The dictionary's sources, for the cards.
    ///   - submission: When the query was submitted.
    internal func guess(
        _ text: String,
        didYouMean: [String],
        steps: GuessLookup,
        sources: [DictionarySource],
        submission: Submission
    ) async {
        let key = SpellingKeys.searchKey(text)
        isGuessing = true
        if var joined = guesses[key], let task = joined.task {
            // D-284: the asks under way now answer this submit.
            joined.text = text
            joined.lookup = latest
            joined.submission = submission
            joined.didYouMean = didYouMean
            joined.isRemembered = false
            guesses[key] = joined
            if !joined.answers.isEmpty {
                let builder = CardBuilder(sources: sources)
                content = Self.guessContent(
                    joined.answers, builder: builder, didYouMean: didYouMean)
                noteAnswer()
                await rememberGuess(key)
            }
            await task.value
            return
        }
        var started = RunningGuess(
            text: text, lookup: latest, submission: submission, didYouMean: didYouMean)
        let task = Task {
            await run(key, asking: text, steps: steps, builder: CardBuilder(sources: sources))
        }
        started.task = task
        guesses[key] = started
        await task.value
    }

    /// The asks of step 7 for one query, from the first engine's answer to the save.
    ///
    /// - Parameters:
    ///   - key: The query's search key, which names its `RunningGuess`.
    ///   - text: The query as first submitted, which the engines are asked.
    ///   - steps: Steps 6 and 7.
    ///   - builder: The card builder.
    private func run(_ key: String, asking text: String, steps: GuessLookup, builder: CardBuilder)
        async
    {
        var asked: Set<SourceCode> = []
        for await ask in steps.stream(for: text) {
            // D-284: an engine that gave nothing was asked all the same.
            asked.insert(ask.source)
            guard let answer = ask.answer, var state = guesses[key] else {
                continue
            }
            state.answers = steps.fallback.ordered(state.answers + [answer])
            guesses[key] = state
            if state.lookup == latest {
                await show(
                    Self.guessContent(
                        state.answers, builder: builder, didYouMean: state.didYouMean))
            }
            // REQ-USR-1, D-276: kept with its first answer, at the moment it was submitted.
            await rememberGuess(key)
        }
        if let state = guesses[key], userData.keepsAnswers(of: state.submission) {
            // REQ-SAVE-1; D-276: not once Clear History ran after the query was submitted.
            await steps.save(state.answers, asked: asked, for: state.text)
        }
        // No wait from here to step 5: a submit that joins sees the asks or their end.
        guard let ended = guesses.removeValue(forKey: key), ended.lookup == latest else {
            return
        }
        // D-308: step 5 builds from parts only when no model answered.
        if ended.answers.isEmpty, await showsComposed(for: ended) {
            return
        }
        isGuessing = false
        // D-269: nothing within the time limit is "No pronunciation found".
        content = Self.guessContent(ended.answers, builder: builder, didYouMean: ended.didYouMean)
        noteAnswer()
    }

    /// Runs step 5 for a query no model answered, and shows what it gives (D-308).
    ///
    /// - Parameter ended: The query's ended guess.
    /// - Returns: True when nothing more is to be shown: step 5 built an entry, its read failed,
    ///   or the user moved on meanwhile; false when "No pronunciation found" is still to show.
    private func showsComposed(for ended: RunningGuess) async -> Bool {
        guard let opened = dictionary else {
            return false
        }
        let composed = await Self.composedContent(
            for: ended.text, in: opened, keyList: keyList, didYouMean: ended.didYouMean)
        // REQ-FB-8, R4-34: the user may have moved on during step 5's reads; a result no longer
        // on screen changes nothing.
        guard ended.lookup == latest else {
            return true
        }
        switch composed {
        case .success(let shown?):
            isGuessing = false
            content = shown
            noteAnswer()
            await userData.remember(ended.text, submitted: ended.submission)
            return true

        case .success(nil):
            return false

        case .failure(let error):
            // REQ-UI-16, D-366: a failed read shows the dictionary problem; a cancelled one is
            // "No pronunciation found", as when step 5 builds nothing.
            guard let problem = DictionaryProblem(error) else {
                return false
            }
            isGuessing = false
            content = .problem(problem)
            return true
        }
    }

    /// Keeps a guessed query among the recent searches, once for each submission, when it has
    /// an answer (REQ-USR-1, D-253, D-276).
    ///
    /// - Parameter key: The query's search key.
    private func rememberGuess(_ key: String) async {
        guard let state = guesses[key], !state.isRemembered, !state.answers.isEmpty else {
            return
        }
        guesses[key]?.isRemembered = true
        await userData.remember(state.text, submitted: state.submission)
    }

    /// Shows a guess's new cards in place of those on screen; a favorite of the earlier card
    /// becomes the new card, so its star stays on (REQ-UI-14, D-280).
    ///
    /// - Parameter new: What the engines' answers now give.
    private func show(_ new: SearchContent) async {
        var earlier: EntryCard?
        if case .cards(let cards, _) = content {
            // D-268: a guess has one card.
            earlier = cards.first
        }
        content = new
        noteAnswer()
        guard let earlier, case .cards(let cards, _) = new, let card = cards.first,
            card != earlier
        else {
            return
        }
        await userData.moveFavorite(from: earlier, to: card)
    }
}
