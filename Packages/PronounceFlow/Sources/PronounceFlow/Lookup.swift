import Foundation
import PronounceKit
import PronounceStore

/// The lookup of a submitted query in the dictionary, steps 1 to 5 of `07` §1: the exact
/// entries, the full-text match on its words, an inflection, typo correction, and for a query
/// of several words a name or phrase of known words, in that order, the first step that gives a
/// result ending it (`outcome(for:correcting:turnedDown:)`); and a compound of one word, the
/// rest of step 5, which runs only after steps 6 and 7 gave nothing (`composed(for:)`,
/// REQ-FLOW-3, A-10, D-247, D-308, D-393).
internal struct Lookup: Sendable {
    /// Where the entries come from.
    internal let reader: any EntryReading

    /// The key list, which steps 2, 4, and 5 wait for (D-249, D-278).
    private let keyList: KeyListLoader?

    /// Step 1's reads.
    internal var exact: ExactLookup { ExactLookup(reader: reader) }

    /// Prepares a lookup.
    ///
    /// - Parameters:
    ///   - reader: Where the entries come from.
    ///   - keyList: The key list, or nil for none.
    internal init(reader: any EntryReading, keyList: KeyListLoader?) {
        self.reader = reader
        self.keyList = keyList
    }

    /// The query with some of its words replaced, and everything between them kept: its
    /// commas, hyphens, slashes, and spaces (REQ-FLOW-5, D-249, D-285).
    ///
    /// - Parameters:
    ///   - words: The query's words as typed, in order.
    ///   - texts: The text to write for each word, in the same order.
    ///   - typed: The query as typed.
    /// - Returns: The query with each word written as its text.
    private static func replacing(_ words: [String], with texts: [String], in typed: String)
        -> String
    {
        var result = String.UnicodeScalarView()
        var rest = typed.unicodeScalars[...]
        for (word, text) in zip(words, texts) {
            // The words are the query's own, in order, so each is found after the one before.
            guard let range = rest.firstRange(of: word.unicodeScalars) else {
                continue
            }
            result.append(contentsOf: rest[..<range.lowerBound])
            result.append(contentsOf: text.unicodeScalars)
            rest = rest[range.upperBound...]
        }
        result.append(contentsOf: rest)
        return String(result)
    }

    /// Looks a query up in steps 1 to 4, then step 5 for several words (D-393); a compound of
    /// one word waits for the models (D-308).
    ///
    /// - Parameters:
    ///   - query: What the user submitted.
    ///   - correcting: False after "Search instead": nothing is corrected, and step 4 only
    ///     offers "Did you mean" (REQ-FLOW-6, D-249).
    ///   - turnedDown: The texts left out of "Did you mean": the correction turned down and
    ///     the display texts of the entries it showed (REQ-FLOW-6, D-249, D-285); none
    ///     otherwise.
    /// - Returns: What the lookup gives.
    /// - Throws: `DictionaryReadError` when the dictionary cannot be read.
    internal func outcome(for query: String, correcting: Bool, turnedDown: Set<String>)
        async throws(DictionaryReadError) -> LookupOutcome
    {
        let typed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        let words = SpellingKeys.typedWords(typed)
        // D-301: words joined only by hyphens are one word for steps 3 and 5.
        let isOneWord = SpellingKeys.isOneWordForWordForms(typed)
        if let answer = try await exactAnswer(typed, isOneWord: isOneWord) {
            return answer
        }
        if words.count > 1,
            let answer = try await answer(
                typed, words: words, correcting: correcting, turnedDown: turnedDown)
        {
            return answer
        }
        // Step 3 (REQ-WF-1 to -3). D-353: a base only the AI answers give is passed over when
        // step 4 corrects the query automatically to another word (D-413).
        if isOneWord {
            let derived = try await inflection(of: typed) {
                guard correcting else {
                    return false
                }
                return await isCorrectedToAnotherWord(typed, skipping: turnedDown)
            }
            if let derived {
                return LookupOutcome(
                    entries: [derived],
                    typed: typed,
                    correction: nil,
                    didYouMean: try await meantInstead(of: typed, turnedDown: turnedDown))
            }
        }
        // Step 4 (REQ-SRCH-4): it ends the lookup only when it corrects automatically.
        var didYouMean: [String] = []
        if let matcher = await matcher() {
            // REQ-FLOW-6, D-285: what was turned down is not offered again.
            let typo = matcher.correction(of: typed, skipping: turnedDown)
            if correcting, let correction = typo.automatic {
                let entries = try await reader.entries(forKey: matcher.key(of: correction))
                if !entries.isEmpty {
                    let shown = SearchCorrection(shown: correction.text, typed: typed)
                    return LookupOutcome(
                        entries: entries, typed: typed, correction: shown, didYouMean: [])
                }
            }
            didYouMean = typo.didYouMean.map(\.text)  // P-SRCH-6: at most so many.
        }
        // D-393: several words make a phrase before the models ask; a compound waits (D-308). An
        // unknown word that is clearly pinyin is said by the table (REQ-WF-7, D-488).
        let known =
            isOneWord
            ? PinyinReading.guess(of: Self.keyed(typed[...])).map { (entry: $0, correction: nil) }
            : try await knownWords(typed, words: words, correcting: correcting)
        return LookupOutcome(
            entries: known.map { [$0.entry] } ?? [],
            typed: typed,
            correction: known?.correction,
            didYouMean: didYouMean)
    }

    /// Step 1: the entries of the query's search key (REQ-READ-1, REQ-FLOW-4), with what a rare
    /// name may have been meant as above them (REQ-FLOW-3, D-497), after a name built
    /// from words that they divide otherwise (REQ-FLOW-12), or the possessive in their place
    /// (REQ-FLOW-9).
    ///
    /// - Parameters:
    ///   - typed: The query as typed.
    ///   - isOneWord: Whether it is one word for the word forms.
    /// - Returns: The answer, or nil when the key has no entry.
    /// - Throws: `DictionaryReadError` when the dictionary cannot be read.
    private func exactAnswer(_ typed: String, isOneWord: Bool)
        async throws(DictionaryReadError) -> LookupOutcome?
    {
        let found = try await exact.sortedEntries(for: typed)
        guard !found.isEmpty else {
            return nil
        }
        if !isOneWord, let built = try await divided(typed, found: found) {
            return built
        }
        let entries = try await possessive(typed, found: found).map { [$0] } ?? found
        let meant = isOneWord ? try await commonNeighbors(of: typed, entries: entries) : []
        return LookupOutcome(entries: entries, typed: typed, correction: nil, didYouMean: meant)
    }

    /// Step 2 for several words: an entry named so, a slip in a phrase, or the name as typed
    /// (REQ-FLOW-11, REQ-FLOW-13, D-489); else the full-text matches, tried once more with each
    /// unknown word corrected (REQ-FLOW-5).
    ///
    /// - Parameters:
    ///   - typed: The query as typed.
    ///   - words: Its words, more than one.
    ///   - correcting: False after "Search instead".
    ///   - turnedDown: The texts left out of "Did you mean" (D-285).
    /// - Returns: The answer, or nil when nothing matches.
    /// - Throws: `DictionaryReadError` when the dictionary cannot be read.
    private func answer(
        _ typed: String, words: [String], correcting: Bool, turnedDown: Set<String>
    ) async throws(DictionaryReadError) -> LookupOutcome? {
        let matches = try await reader.fullTextMatches(
            for: typed, limit: FlowConstants.fullTextMatchesRead)
        let isJoined = SpellingKeys.isOneWordForWordForms(typed)
        let answer =
            isJoined
            ? try await hyphenated(typed, matches: matches, turnedDown: turnedDown)
            : try await phrase(
                typed, matches: matches, correcting: correcting, turnedDown: turnedDown)
        if let answer {
            return answer
        }
        if !matches.isEmpty {
            return LookupOutcome(entries: matches, typed: typed, correction: nil, didYouMean: [])
        }
        return correcting ? try await correctingEachWord(typed, words: words) : nil
    }

    /// Step 5 for several words of which some is unknown, before the models (D-393): when
    /// correcting, a name or phrase of the words that P-SRCH-5 would correct alone, shown as a
    /// correction (REQ-FLOW-6); else one whose unknown words are clearly pinyin (REQ-WF-7).
    ///
    /// Step 2's second try may take any word's best match, since it then needs an entry with
    /// every word; a built phrase needs only each word, so a word is replaced only by a
    /// correction step 4 would make of it alone, and a name the dictionary lacks is not
    /// turned into another.
    ///
    /// - Parameters:
    ///   - typed: The query as typed.
    ///   - words: Its words, as step 2 splits them.
    ///   - correcting: False after "Search instead": the words stay as typed.
    /// - Returns: The built entry and its correction, or nil when some word is unknown.
    /// - Throws: `DictionaryReadError` when the dictionary cannot be read.
    private func knownWords(_ typed: String, words: [String], correcting: Bool)
        async throws(DictionaryReadError) -> (entry: Entry, correction: SearchCorrection?)?
    {
        if correcting,
            let shown = try await correctedText(typed, words: words, automatic: true),
            let built = try await name(of: shown, guessingPinyin: true)
        {
            return (built.entry, SearchCorrection(shown: shown, typed: typed))
        }
        return try await name(of: typed, guessingPinyin: true).map { ($0.entry, nil) }
    }

    /// Step 5, which runs after steps 6 and 7 gave nothing (REQ-WF-4 to -6, D-308): a
    /// compound for one word, words joined only by hyphens included (D-301), or a name made of
    /// known words for several.
    ///
    /// - Parameter query: What the user submitted.
    /// - Returns: The composed entry, or nil.
    /// - Throws: `DictionaryReadError` when the dictionary cannot be read.
    internal func composed(for query: String) async throws(DictionaryReadError) -> Entry? {
        let typed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        // D-301: a hyphen-joined word is one word, looked up whole (R4-11). D-393: several
        // words were tried before the models, in `outcome(for:correcting:turnedDown:)`.
        guard SpellingKeys.wordFormWords(typed).count == 1 else {
            return nil
        }
        return try await compound(of: typed)
    }

    /// The key list's matcher, once the list has loaded (REQ-SRCH-4).
    ///
    /// - Returns: The matcher, or nil when there is no key list or its load failed, so that
    ///   step 2's second try, step 4, and step 5's compounds are skipped (D-249, D-278).
    internal func matcher() async -> KeyMatcher? {
        await keyList?.finished()?.matcher
    }

    /// Whether step 4 corrects a query automatically (P-SRCH-5) to a word that step 3 could not
    /// have built it from, which step 3 asks before it builds from a base only the AI answers
    /// give (D-353).
    ///
    /// A correction to the base itself, of *Indyas* to *Indya*, is no reason against the form,
    /// and an apostrophe typed before a last s is no typo (D-413).
    ///
    /// - Parameters:
    ///   - typed: The query as typed.
    ///   - turnedDown: The texts step 4 leaves out (D-285).
    /// - Returns: True when the key list has loaded and gives such a correction.
    private func isCorrectedToAnotherWord(_ typed: String, skipping turnedDown: Set<String>)
        async -> Bool
    {
        guard !SpellingKeys.endsInPossessive(typed), let matcher = await matcher(),
            let correction = matcher.correction(of: typed, skipping: turnedDown).automatic
        else {
            return false
        }
        let corrected = matcher.key(of: correction)
        return !InflectionBase.candidates(of: typed).contains { base in
            SpellingKeys.searchKey(base.text) == corrected
        }
    }

    /// Step 2's second try: each word that is not a key, and that no key starts with, takes its
    /// best whole-key match, and the full-text match runs once more (REQ-FLOW-5, D-249, D-285).
    ///
    /// The correction names the query as typed with only those words replaced by their display
    /// texts: *peabdoy, massachusetts* is shown as "Peabody, massachusetts". A word that some
    /// key starts with may only be unfinished, so it stays: *peabdoy massach* finds Peabody,
    /// Massachusetts.
    ///
    /// - Parameters:
    ///   - typed: The query as typed.
    ///   - words: Its words as typed.
    /// - Returns: The corrected result, or nil when nothing changed or nothing matched.
    /// - Throws: `DictionaryReadError` when the dictionary cannot be read.
    private func correctingEachWord(_ typed: String, words: [String])
        async throws(DictionaryReadError) -> LookupOutcome?
    {
        guard let shown = try await correctedText(typed, words: words, automatic: false) else {
            return nil
        }
        let matches = try await reader.fullTextMatches(
            for: shown, limit: FlowConstants.fullTextMatchesRead)
        guard !matches.isEmpty else {
            return nil
        }
        return LookupOutcome(
            entries: matches,
            typed: typed,
            correction: SearchCorrection(shown: shown, typed: typed),
            didYouMean: [])
    }

    /// The query with each word that is not a key, nor the start of one, replaced by its best
    /// whole-key match, as step 2's second try corrects it (D-249, D-285), or only by the match
    /// P-SRCH-5 corrects that word to alone (D-393).
    ///
    /// - Parameters:
    ///   - typed: The query as typed.
    ///   - words: Its words as typed.
    ///   - automatic: Whether a word takes only its automatic correction (P-SRCH-5).
    /// - Returns: The corrected query, or nil without the key list or when no word changed.
    /// - Throws: `DictionaryReadError` when the dictionary cannot be read.
    private func correctedText(_ typed: String, words: [String], automatic: Bool)
        async throws(DictionaryReadError) -> String?
    {
        guard let matcher = await matcher() else {
            return nil
        }
        var changed = false
        var corrected: [String] = []
        for word in words {
            // D-285: a key, or the start of one, is left as typed, one the list does not have
            // too (D-404).
            if matcher.prefixMatches(of: word, count: 1).isEmpty,
                let best = automatic
                    ? matcher.correction(of: word).automatic
                    : matcher.correctionMatches(of: word, count: 1).first,
                try await !reader.startsUnlistedKey(word)
            {
                corrected.append(best.text)
                changed = true
            } else {
                corrected.append(word)
            }
        }
        return changed ? Self.replacing(words, with: corrected, in: typed) : nil
    }
}
