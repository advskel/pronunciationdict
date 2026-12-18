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
    /// - Returns: The answers; none when none is saved or it cannot be read.
    internal func saved(for query: String) async -> [EngineAnswer] {
        let key = SpellingKeys.searchKey(query)
        guard let store, !key.isEmpty, let row = try? await store.savedAnswer(key: key) else {
            return []
        }
        let answers = SavedAnswerText.answers(from: row.records, query: query, fallback: fallback)
        guard !answers.isEmpty else {
            return []
        }
        try? await store.markAnswerUsed(key: key, at: clock.now())
        return answers
    }

    /// Step 7: the engines' answers as they come (REQ-FB-6); the caller saves them once all
    /// have come (REQ-SAVE-1).
    ///
    /// - Parameter query: The query as typed.
    /// - Returns: The answers, as each engine finishes.
    internal func stream(for query: String) -> AsyncStream<EngineAnswer> {
        fallback.answerStream(for: query)
    }

    /// Whether an engine that did not answer a saved answer is available now (REQ-SAVE-2).
    ///
    /// - Parameter saved: The answers saved before.
    /// - Returns: True when one is.
    internal func hasNewEngine(besides saved: [EngineAnswer]) async -> Bool {
        await fallback.hasNewEngine(besides: Set(saved.map(\.source)))
    }

    /// REQ-SAVE-2: asks each available engine that did not answer before, and saves the answer
    /// with what it adds.
    ///
    /// - Parameters:
    ///   - query: The query as typed.
    ///   - saved: The answers saved before.
    /// - Returns: The answers with the new ones, in P-FB-3's order; none when no engine added
    ///   one.
    internal func refreshed(for query: String, saved: [EngineAnswer]) async -> [EngineAnswer] {
        let answered = Set(saved.map(\.source))
        guard await fallback.hasNewEngine(besides: answered) else {
            return []
        }
        let added = await fallback.answers(for: query, skipping: answered)
        guard !added.isEmpty else {
            return []
        }
        let all = fallback.ordered(saved + added)
        await save(all, for: query)
        return all
    }

    /// REQ-SAVE-3: deletes every saved answer whose key the dictionary has.
    ///
    /// - Parameter keyList: The dictionary's search keys.
    internal func sweep(keyList: LoadedKeyList) async {
        guard let store, let keys = try? await store.savedAnswerKeys() else {
            return
        }
        let known = keys.filter { keyList.matcher.contains(key: $0) }
        try? await store.deleteSavedAnswers(keys: known)
    }

    /// Saves answers under the query's search key, with the engines that answered, when there
    /// are any (REQ-SAVE-1).
    ///
    /// - Parameters:
    ///   - answers: The answers, in P-FB-3's order.
    ///   - query: The query as typed.
    internal func save(_ answers: [EngineAnswer], for query: String) async {
        let key = SpellingKeys.searchKey(query)
        guard let store, !answers.isEmpty, !key.isEmpty else {
            return
        }
        let text = SavedAnswerText.text(of: answers)
        try? await store.saveAnswer(
            key: key,
            query: query,
            records: text.records,
            engines: text.engines,
            at: clock.now()
        )
    }
}
