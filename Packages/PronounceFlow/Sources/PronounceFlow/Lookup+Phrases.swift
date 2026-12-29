import PronounceKit
import PronounceStore

/// The steps of the lookup for a query of several words, before a word is corrected (`07` §1,
/// REQ-FLOW-11 to REQ-FLOW-13, D-489).
extension Lookup {
    /// Whether an entry can be the phrase that a slip meant: a thing without a context, and no
    /// person, name, or character, since those are spelled in many ways (REQ-FLOW-13).
    ///
    /// - Parameter entry: The entry.
    /// - Returns: True when it can.
    private static func isPhraseWithoutBearer(_ entry: Entry) -> Bool {
        entry.context.isEmpty && ![.person, .name, .fiction].contains(entry.kind)
    }

    /// Step 1's answer for several words when every entry with their letters is divided otherwise
    /// into words and the name built from the typed words comes before them (REQ-FLOW-12).
    ///
    /// - Parameters:
    ///   - typed: The query as typed.
    ///   - found: The entries of its search key, not empty.
    /// - Returns: The name with those entries after it, or nil when they answer the query.
    /// - Throws: `DictionaryReadError` when the dictionary cannot be read.
    internal func divided(_ typed: String, found: [Entry]) async throws(DictionaryReadError)
        -> LookupOutcome?
    {
        guard found.allSatisfy({ BuiltName.isDividedOtherwise($0, from: typed) }),
            let built = try await name(of: typed, guessingPinyin: false),
            built.comesBefore(found)
        else {
            return nil
        }
        return LookupOutcome(
            entries: [built.entry] + found, typed: typed, correction: nil, didYouMean: [])
    }

    /// The answer of the dictionary's own words for a query of several: the entries named just so;
    /// else, when every word is known, a common phrase one slip away, or the name as typed with
    /// the entries that have its words after it (REQ-FLOW-11, D-489).
    ///
    /// - Parameters:
    ///   - typed: The query as typed.
    ///   - matches: Its full-text matches.
    ///   - correcting: False after "Search instead": no slip is corrected.
    ///   - turnedDown: The texts left out of "Did you mean" (D-285).
    /// - Returns: The answer, or nil when nothing is named so and some word is unknown.
    /// - Throws: `DictionaryReadError` when the dictionary cannot be read.
    internal func phrase(
        _ typed: String, matches: [Entry], correcting: Bool, turnedDown: Set<String>
    ) async throws(DictionaryReadError) -> LookupOutcome? {
        let words = SpellingKeys.tokens(typed)
        let ways = matches.map { (entry: $0, way: QueryMatch.of($0, to: words)) }
        for way in [QueryMatch.namedSo, .placeInRegion] {
            let named = ways.filter { $0.way == way }.map(\.entry)
            if !named.isEmpty {
                return LookupOutcome(
                    entries: named, typed: typed, correction: nil, didYouMean: [])
            }
        }
        guard let built = try await name(of: typed, guessingPinyin: false) else {
            return nil
        }
        let matcher = await self.matcher()
        // One walk over the key list gives both (P-SRCH-5, P-SRCH-12).
        let near = matcher?.nearest(to: typed) ?? []
        if correcting, let matcher,
            let slip = try await slip(in: typed, near: near, matcher: matcher)
        {
            return slip
        }
        return LookupOutcome(
            entries: [built.entry] + ways.filter { $0.way == .everyWord }.map(\.entry),
            typed: typed,
            correction: nil,
            didYouMean: offered(near, for: typed, turnedDown: turnedDown, by: matcher)
        )
    }

    /// The look-alikes of a query that is answered as typed, which are only offered (REQ-SRCH-4).
    ///
    /// - Parameters:
    ///   - near: The whole keys near the query.
    ///   - typed: The query as typed.
    ///   - turnedDown: The texts left out (D-285).
    ///   - matcher: The key list's matcher, or nil when the list failed to load.
    /// - Returns: Their display texts, best first.
    private func offered(
        _ near: [KeyMatch], for typed: String, turnedDown: Set<String>, by matcher: KeyMatcher?
    ) -> [String] {
        let left = near.filter { !turnedDown.contains($0.text) }
        return matcher?.correction(of: typed, among: left).didYouMean.map(\.text) ?? []
    }

    /// The answer for a single hyphenated name that no entry is named: the name said from its parts
    /// (REQ-WF-10, D-520), then the entries that have all of them, as for a name of several words.
    ///
    /// - Parameters:
    ///   - typed: The query as typed.
    ///   - matches: Its full-text matches.
    ///   - turnedDown: The texts left out of "Did you mean" (D-285).
    /// - Returns: The answer, or nil when an entry is named so or some part is no name.
    /// - Throws: `DictionaryReadError` when the dictionary cannot be read.
    internal func hyphenated(_ typed: String, matches: [Entry], turnedDown: Set<String>)
        async throws(DictionaryReadError) -> LookupOutcome?
    {
        let words = SpellingKeys.tokens(typed)
        let ways = matches.map { (entry: $0, way: QueryMatch.of($0, to: words)) }
        // Hyphens join the words in their order: *Newton-John* is not John Newton.
        let named = ways.filter { way in
            way.way == .namedSo && SpellingKeys.tokens(way.entry.spelling) == words
        }
        guard named.isEmpty, let built = try await doubleName(of: typed) else {
            return nil
        }
        let matcher = await self.matcher()
        let near = matcher?.nearest(to: typed) ?? []
        return LookupOutcome(
            entries: [built.entry] + ways.filter { $0.way == .everyWord }.map(\.entry),
            typed: typed,
            correction: nil,
            didYouMean: offered(near, for: typed, turnedDown: turnedDown, by: matcher)
        )
    }

    /// The common phrase that a query of known words misspells or cuts short (REQ-FLOW-13,
    /// P-SRCH-12): "ice crean", "new yor".
    ///
    /// - Parameters:
    ///   - typed: The query as typed.
    ///   - near: The whole keys near it.
    ///   - matcher: The key list's matcher.
    /// - Returns: The phrase as a correction, or nil.
    /// - Throws: `DictionaryReadError` when the dictionary cannot be read.
    private func slip(in typed: String, near: [KeyMatch], matcher: KeyMatcher)
        async throws(DictionaryReadError) -> LookupOutcome?
    {
        let words = SpellingKeys.tokens(typed)
        var best: (gain: Int, outcome: LookupOutcome)?
        for match in matcher.phraseCandidates(for: typed, near: near) {
            let entries = try await reader.entries(forKey: matcher.key(of: match))
            for entry in entries where Self.isPhraseWithoutBearer(entry) {
                if let gain = matcher.phraseSlipGain(
                    of: words, to: SpellingKeys.tokens(entry.spelling)),
                    gain > best?.gain ?? 0
                {
                    let shown = SearchCorrection(shown: entry.spelling, typed: typed)
                    best = (
                        gain,
                        LookupOutcome(
                            entries: entries, typed: typed, correction: shown, didYouMean: [])
                    )
                }
            }
        }
        return best?.outcome
    }
}
