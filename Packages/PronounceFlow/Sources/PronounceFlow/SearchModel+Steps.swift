import PronounceFallback
import PronounceKit
import PronounceStore

/// The steps that run off the main actor (REQ-ARCH-5): the lookup and the suggestions.
extension SearchModel {
    /// Runs the steps of the lookup and builds what the area shows, off the main actor
    /// (`07` §1, REQ-ARCH-5): steps 1 to 4 in the dictionary, then, when they give nothing,
    /// step 6's saved answer or step 7's engines, below any "Did you mean" words (REQ-FLOW-3);
    /// step 5 follows the engines (D-308).
    ///
    /// - Parameters:
    ///   - text: What the user submitted.
    ///   - opened: The dictionary.
    ///   - keyList: The key list, which the typo steps wait for (D-249).
    ///   - guesses: Steps 6 and 7.
    ///   - turnedDown: After "Search instead", which looks up the text without correcting it
    ///     (REQ-FLOW-6), the texts step 4 leaves out (D-285); none otherwise.
    /// - Returns: The content, with step 6's saved answer when it gave it (else nil), or the
    ///   error of a failed read; `.guessing` when step 7 is still to run.
    @concurrent
    nonisolated internal static func look(
        up text: String,
        in opened: OpenedDictionary,
        keyList: KeyListLoader,
        guesses: GuessLookup,
        turnedDown: Set<String>
    ) async -> Result<(content: SearchContent, saved: SavedAnswer?), DictionaryReadError> {
        do throws(DictionaryReadError) {
            let outcome = try await Lookup(reader: opened.reader, keyList: keyList).outcome(
                for: text, correcting: turnedDown.isEmpty, turnedDown: turnedDown)
            let builder = CardBuilder(sources: opened.sources)
            let cards = builder.cards(for: outcome.entries, typed: outcome.text)
            if let correction = outcome.correction {
                return .success((.corrected(correction, cards), nil))
            }
            guard cards.isEmpty else {
                return .success((.cards(cards, didYouMean: outcome.didYouMean), nil))
            }
            guard let saved = await guesses.saved(for: text) else {
                // Step 7 runs on the main actor, so each answer shows as it comes (REQ-FB-6).
                return .success((.guessing(didYouMean: outcome.didYouMean), nil))
            }
            let shown = guessContent(
                saved.answers, builder: builder, didYouMean: outcome.didYouMean)
            return .success((shown, saved))
        } catch {
            return .failure(error)
        }
    }

    /// Step 5, after steps 6 and 7 gave nothing, off the main actor (REQ-WF-4 to -6, D-308).
    ///
    /// - Parameters:
    ///   - text: What the user submitted.
    ///   - opened: The dictionary.
    ///   - keyList: The key list, which a compound waits for (D-278).
    ///   - didYouMean: Step 4's "Did you mean" words, shown above (REQ-FLOW-3).
    /// - Returns: The composed entry's card, nil when step 5 builds nothing, or the error of a
    ///   failed read, which shows the dictionary problem as in the other steps (REQ-UI-16,
    ///   D-366).
    @concurrent
    nonisolated internal static func composedContent(
        for text: String,
        in opened: OpenedDictionary,
        keyList: KeyListLoader,
        didYouMean: [String]
    ) async -> Result<SearchContent?, DictionaryReadError> {
        let lookup = Lookup(reader: opened.reader, keyList: keyList)
        let entry: Entry?
        do throws(DictionaryReadError) {
            entry = try await lookup.composed(for: text)
        } catch {
            return .failure(error)
        }
        guard let entry else {
            return .success(nil)
        }
        let cards = CardBuilder(sources: opened.sources).cards(for: [entry], typed: text)
        return .success(cards.isEmpty ? nil : .cards(cards, didYouMean: didYouMean))
    }

    /// What the area shows for the engines' answers (REQ-UI-12, REQ-UI-23).
    ///
    /// - Parameters:
    ///   - answers: The answers.
    ///   - builder: The card builder.
    ///   - didYouMean: Step 4's "Did you mean" words, shown above (REQ-FLOW-3).
    /// - Returns: The cards, or "No pronunciation found" when no engine answered.
    nonisolated internal static func guessContent(
        _ answers: [EngineAnswer], builder: CardBuilder, didYouMean: [String]
    ) -> SearchContent {
        // D-268: a guess is one entry, so no text places its card.
        let cards = builder.cards(for: GuessEntries.entries(from: answers), typed: "")
        return cards.isEmpty
            ? .nothingFound(didYouMean: didYouMean) : .cards(cards, didYouMean: didYouMean)
    }

    /// Finds the suggestions for a text and the time they took, off the main actor
    /// (REQ-SRCH-5).
    ///
    /// - Parameters:
    ///   - text: What the user typed.
    ///   - opened: The dictionary.
    ///   - keyList: The key list's loader.
    ///   - clock: The clock the search is timed on.
    /// - Returns: The suggestions, or the error of a failed read, with the figures.
    @concurrent
    nonisolated internal static func suggestions(
        for text: String, in opened: OpenedDictionary, keyList: KeyListLoader, clock: FlowClock
    ) async -> (Result<[String], DictionaryReadError>, SuggestionTimes) {
        let elapsed = clock.start()
        let loaded = await keyList.loaded
        let search = SuggestionSearch(reader: opened.reader, keyList: loaded)
        let outcome: Result<[String], DictionaryReadError>
        do throws(DictionaryReadError) {
            outcome = .success(try await search.suggestions(for: text))
        } catch {
            outcome = .failure(error)
        }
        // P-DEV-3: timed from the end of the pause until the suggestions are ready (D-240).
        let times = SuggestionTimes(
            search: elapsed(), listLoad: loaded?.loadTime, listBytes: loaded?.byteCount)
        return (outcome, times)
    }

    /// Reads the card of the warm-up word off the main actor (P-DEV-4, O-252).
    ///
    /// - Parameter opened: The open dictionary.
    /// - Returns: The word's first card, or nil when it cannot be read.
    @concurrent
    nonisolated internal static func warmUpCard(in opened: OpenedDictionary) async -> EntryCard? {
        let entries = try? await ExactLookup(reader: opened.reader)
            .sortedEntries(for: FlowConstants.warmUpWord)
        return CardBuilder(sources: opened.sources)
            .cards(for: entries ?? [], typed: FlowConstants.warmUpWord).first
    }
}
