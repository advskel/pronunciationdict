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
        if correcting, let matcher, let slip = try await slip(in: typed, matcher: matcher) {
            return slip
        }
        // REQ-SRCH-4: a look-alike is only offered.
        let offered = matcher?.correction(of: typed, skipping: turnedDown).didYouMean ?? []
        return LookupOutcome(
            entries: [built.entry] + ways.filter { $0.way == .everyWord }.map(\.entry),
            typed: typed,
            correction: nil,
            didYouMean: offered.map(\.text)
        )
    }

    /// The common phrase that a query of known words misspells or cuts short (REQ-FLOW-13,
    /// P-SRCH-12): "ice crean", "new yor".
    ///
    /// - Parameters:
    ///   - typed: The query as typed.
    ///   - matcher: The key list's matcher.
    /// - Returns: The phrase as a correction, or nil.
    /// - Throws: `DictionaryReadError` when the dictionary cannot be read.
    private func slip(in typed: String, matcher: KeyMatcher) async throws(DictionaryReadError)
        -> LookupOutcome?
    {
        let words = SpellingKeys.tokens(typed)
        var best: (gain: Int, outcome: LookupOutcome)?
        for match in matcher.phraseCandidates(for: typed) {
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
