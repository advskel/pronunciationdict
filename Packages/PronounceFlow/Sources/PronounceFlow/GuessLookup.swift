import PronounceFallback
import PronounceKit
import PronounceStore

/// Steps 6 and 7 of the lookup (`07` §1, §5): a saved answer, else the engines, and the saved
/// answers kept up to date.
internal struct GuessLookup: Sendable {
    /// The engines.
    internal let fallback: Fallback

    /// The phone's own data, or nil when it cannot be used this launch (REQ-USR-7).
    internal let store: UserStore?

    /// The time of a save.
    internal let clock: WallClock

    /// Step 6: the saved answer under the query's search key, marked used (D-262).
    ///
    /// - Parameter query: The query as typed.
    /// - Returns: The saved answer; nil when none is saved or it cannot be read.
    internal func saved(for query: String) async -> SavedAnswer? {
        let key = SpellingKeys.searchKey(query)
        guard let store, !key.isEmpty, let row = try? await store.savedAnswer(key: key),
            let saved = SavedAnswerText.answer(
                from: row.records, engines: row.engines, query: query, fallback: fallback)
        else {
            return nil
        }
        // D-262: an answer that was shown is the last to go when P-FB-5 is reached.
        try? await store.markAnswerUsed(key: key, at: clock.now())
        return saved
    }

    /// Step 7: what comes of asking each available engine, as it finishes (REQ-FB-6); the
    /// caller saves the answers once all have come (REQ-SAVE-1).
    ///
    /// - Parameter query: The query as typed.
    /// - Returns: One ask for each engine that was available, as it finishes.
    internal func stream(for query: String) -> AsyncStream<EngineAsk> {
        fallback.askStream(for: query)
    }

    /// Whether an engine that was not asked for a saved answer is available now (REQ-SAVE-2,
    /// D-284), checked off the main actor (REQ-ARCH-5).
    ///
    /// - Parameter saved: The saved answer.
    /// - Returns: True when one is.
    @concurrent
    internal func hasNewEngine(besides saved: SavedAnswer) async -> Bool {
        await fallback.hasNewEngine(besides: saved.asked)
    }

    /// REQ-SAVE-2: asks each available engine that was not asked for a saved answer, off the
    /// main actor (REQ-ARCH-5, D-284).
    ///
    /// - Parameters:
    ///   - query: The query as typed.
    ///   - saved: The saved answer.
    /// - Returns: The saved answer with the engines now asked and what they answered, in
    ///   P-FB-3's order; nil when no engine was asked.
    @concurrent
    internal func asking(_ query: String, beyond saved: SavedAnswer) async -> SavedAnswer? {
        var answers = saved.answers
        var asked = saved.asked
        for await ask in fallback.askStream(for: query, skipping: saved.asked) {
            asked.insert(ask.source)
            if let answer = ask.answer {
                answers.append(answer)
            }
        }
        guard asked != saved.asked else {
            return nil
        }
        return SavedAnswer(answers: fallback.ordered(answers), asked: asked)
    }

    /// REQ-SAVE-3: deletes every saved answer whose key the dictionary has.
    ///
    /// The key list does not hold every key (D-404), so the dictionary is asked for a key the
    /// list lacks, and only for such a one. A read that fails leaves the answer.
    ///
    /// - Parameters:
    ///   - keyList: The dictionary's listed search keys.
    ///   - reader: Where the dictionary is read.
    internal func sweep(keyList: LoadedKeyList, reader: any EntryReading) async {
        await sweep { key in
            if keyList.matcher.contains(key: key) {
                return true
            }
            let entries = try? await reader.entries(forKey: key)
            return entries?.isEmpty == false
        }
    }

    /// REQ-SAVE-3: deletes every saved answer whose key is known, the keys matched off the main
    /// actor (REQ-ARCH-5).
    ///
    /// - Parameter isKnown: Whether the dictionary has a key.
    @concurrent
    internal func sweep(isKnown: @Sendable (String) async -> Bool) async {
        guard let store, let keys = try? await store.savedAnswerKeys() else {
            return
        }
        var known: [String] = []
        for key in keys where await isKnown(key) {
            known.append(key)
        }
        try? await store.deleteSavedAnswers(keys: known)
    }

    /// Saves answers under the query's search key, with every engine that was asked, when there
    /// are any answers (REQ-SAVE-1, D-284).
    ///
    /// - Parameters:
    ///   - answers: The answers, in P-FB-3's order.
    ///   - asked: The engines that were asked, whether they answered or not.
    ///   - query: The query as typed.
    internal func save(_ answers: [EngineAnswer], asked: Set<SourceCode>, for query: String) async {
        let key = SpellingKeys.searchKey(query)
        guard let store, !answers.isEmpty, !key.isEmpty else {
            return
        }
        // P-FB-3's order, then an engine this build does not have, by its code.
        let order = fallback.engines.map(\.source)
        let others = asked.subtracting(order).sorted { $0.rawValue < $1.rawValue }
        let text = SavedAnswerText.text(of: answers, asked: order.filter(asked.contains) + others)
        try? await store.saveAnswer(
            key: key,
            query: query,
            records: text.records,
            engines: text.engines,
            at: clock.now()
        )
    }
}
