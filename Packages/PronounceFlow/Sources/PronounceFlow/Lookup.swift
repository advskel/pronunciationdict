import Foundation
import PronounceKit
import PronounceStore

/// The lookup of a submitted query in the dictionary, steps 1 to 5 of `07` §1: the exact
/// entries, the full-text match on its words, an inflection, and typo correction, in that
/// order, the first step that gives a result ending it (`outcome(for:correcting:turnedDown:)`);
/// and composition, step 5, which runs only after steps 6 and 7 gave nothing
/// (`composed(for:)`, REQ-FLOW-3, A-10, D-247, D-308).
internal struct Lookup: Sendable {
    /// Where the entries come from.
    private let reader: any EntryReading

    /// The key list, which steps 2, 4, and 5 wait for (D-249, D-278).
    private let keyList: KeyListLoader?

    /// Step 1's reads.
    private var exact: ExactLookup { ExactLookup(reader: reader) }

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

    /// The two parts of a compound as the query spells them, so that each part's entries come
    /// in step 1's order for what was typed (D-277): *padstand* is built from *pad*, not PAD.
    ///
    /// - Parameters:
    ///   - typed: The query as typed.
    ///   - split: The split of its search key.
    /// - Returns: The parts as typed, without the characters at their ends that a search key
    ///   ignores; the keys themselves when the query's letters do not part at the split.
    private static func typedParts(of typed: String, split: CompoundSplit)
        -> (first: String, second: String)
    {
        var end = typed.startIndex
        while end < typed.endIndex {
            typed.formIndex(after: &end)
            if SpellingKeys.searchKey(String(typed[..<end])) == split.first {
                return (keyed(typed[..<end]), keyed(typed[end...]))
            }
        }
        return (split.first, split.second)
    }

    /// A part of a query without the characters at its ends that a search key ignores, such as
    /// a period (REQ-KEY-1).
    ///
    /// - Parameter part: The part as typed.
    /// - Returns: The part from its first to its last character that the search key keeps.
    private static func keyed(_ part: Substring) -> String {
        let ignored: (Character) -> Bool = { SpellingKeys.searchKey(String($0)).isEmpty }
        return String(part.drop(while: ignored).reversed().drop(while: ignored).reversed())
    }

    /// Looks a query up in steps 1 to 4; step 5 waits for the models (D-308).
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
        // Step 1 (REQ-READ-1, REQ-FLOW-4).
        let found = try await exact.entries(for: typed)
        if !found.isEmpty {
            return LookupOutcome(entries: found, correction: nil, didYouMean: [])
        }
        let words = SpellingKeys.typedWords(typed)
        // Step 2 (REQ-FLOW-5).
        if words.count > 1 {
            let matches = try await reader.fullTextMatches(for: typed, limit: nil)
            if !matches.isEmpty {
                return LookupOutcome(entries: matches, correction: nil, didYouMean: [])
            }
            if correcting, let corrected = try await correctingEachWord(typed, words: words) {
                return corrected
            }
        }
        // D-301: words joined only by hyphens are one word for steps 3 and 5.
        let isOneWord = SpellingKeys.isOneWordForWordForms(typed)
        // Step 3 (REQ-WF-1 to -3). D-353: a base only the AI answers give is passed over when
        // step 4 corrects the query automatically.
        if isOneWord {
            let derived = try await inflection(of: typed) {
                guard correcting else {
                    return false
                }
                return await hasAutomaticCorrection(typed, skipping: turnedDown)
            }
            if let derived {
                return LookupOutcome(entries: [derived], correction: nil, didYouMean: [])
            }
        }
        // Step 4 (REQ-SRCH-4): it ends the lookup only when it corrects automatically.
        var didYouMean: [String] = []
        if let matcher = await matcher() {
            // REQ-FLOW-6, D-285: what was turned down is not offered again.
            let typo = matcher.correction(of: typed, skipping: turnedDown)
            if correcting, let correction = typo.automatic {
                let entries = try await exact.entries(
                    forKey: matcher.key(of: correction), typed: correction.text)
                if !entries.isEmpty {
                    return LookupOutcome(
                        entries: entries,
                        correction: SearchCorrection(shown: correction.text, typed: typed),
                        didYouMean: [])
                }
            }
            // P-SRCH-6: at most so many words, which `correction(of:)` gives.
            didYouMean = typo.didYouMean.map(\.text)
        }
        // D-308: step 5 runs only after the models give nothing (`composed(for:)`).
        return LookupOutcome(entries: [], correction: nil, didYouMean: didYouMean)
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
        // D-301: a hyphen-joined word is one word of a name, looked up whole (R4-11).
        let words = SpellingKeys.wordFormWords(typed)
        guard !words.isEmpty else {
            return nil
        }
        return words.count == 1
            ? try await compound(of: typed)
            : try await name(of: typed, words: words)
    }

    /// The key list's matcher, once the list has loaded (REQ-SRCH-4).
    ///
    /// - Returns: The matcher, or nil when there is no key list or its load failed, so that
    ///   step 2's second try, step 4, and step 5's compounds are skipped (D-249, D-278).
    private func matcher() async -> KeyMatcher? {
        await keyList?.finished()?.matcher
    }

    /// Whether step 4 corrects a query automatically (P-SRCH-5), which step 3 asks before it
    /// builds from a base only the AI answers give (D-353).
    ///
    /// - Parameters:
    ///   - typed: The query as typed.
    ///   - turnedDown: The texts step 4 leaves out (D-285).
    /// - Returns: True when the key list has loaded and gives an automatic correction.
    private func hasAutomaticCorrection(_ typed: String, skipping turnedDown: Set<String>)
        async -> Bool
    {
        guard let matcher = await matcher() else {
            return false
        }
        return matcher.correction(of: typed, skipping: turnedDown).automatic != nil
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
        guard let matcher = await matcher() else {
            return nil
        }
        var changed = false
        var corrected: [String] = []
        for word in words {
            // D-285: a key, or the start of one, is left as typed.
            if matcher.prefixMatches(of: word, count: 1).isEmpty,
                let best = matcher.correctionMatches(of: word, count: 1).first
            {
                corrected.append(best.text)
                changed = true
            } else {
                corrected.append(word)
            }
        }
        guard changed else {
            return nil
        }
        let shown = Self.replacing(words, with: corrected, in: typed)
        let matches = try await reader.fullTextMatches(for: shown, limit: nil)
        guard !matches.isEmpty else {
            return nil
        }
        return LookupOutcome(
            entries: matches,
            correction: SearchCorrection(shown: shown, typed: typed),
            didYouMean: [])
    }

    /// Step 3: an inflection of a one-word query (REQ-WF-1 to -3).
    ///
    /// The bases are tried as `WordForms.inflection(of:bases:skipsGeneratedOnly:)` tries them,
    /// as `gaps` does too (D-244, D-354); a base's entries come in step 1's order for the base
    /// as typed (D-248, D-277).
    ///
    /// - Parameters:
    ///   - typed: The query as typed.
    ///   - skipsGeneratedOnly: Whether a base only the AI answers give is passed over (D-353);
    ///     asked only when such a base would be used.
    /// - Returns: The derived entry, or nil.
    /// - Throws: `DictionaryReadError` when the dictionary cannot be read.
    private func inflection(of typed: String, skipsGeneratedOnly: () async -> Bool = { false })
        async throws(DictionaryReadError) -> Entry?
    {
        var basesRead: [(base: InflectionBase, entries: [Entry])] = []
        for base in InflectionBase.candidates(of: typed) {
            basesRead.append((base, try await exact.entries(for: base.text)))
        }
        return await WordForms.inflection(
            of: typed, bases: basesRead, skipsGeneratedOnly: skipsGeneratedOnly)
    }

    /// Step 5 for one word: a compound of two `word` entries, split by D-246 (REQ-WF-4).
    ///
    /// Each part's entries come in step 1's order for the part as the query spells it (D-277).
    /// Without the key list there is no compound: no read gives one key's popularity (D-278).
    ///
    /// - Parameter typed: The query as typed.
    /// - Returns: The composed entry, or nil.
    /// - Throws: `DictionaryReadError` when the dictionary cannot be read.
    private func compound(of typed: String) async throws(DictionaryReadError) -> Entry? {
        // D-278: skipped when the key list failed to load, as step 4 is.
        guard let matcher = await matcher() else {
            return nil
        }
        let key = SpellingKeys.searchKey(typed)
        let splits = CompoundSplit.ranked(of: key) { matcher.popularity(ofKey: $0) }
        for split in splits {
            let parts = Self.typedParts(of: typed, split: split)
            let first = try await exact.entries(forKey: split.first, typed: parts.first)
                .first { $0.kind == .word }
            let second = try await exact.entries(forKey: split.second, typed: parts.second)
                .first { $0.kind == .word }
            if let first, let second,
                let composed = WordForms.compound(spelling: typed, first: first, second: second)
            {
                return composed
            }
        }
        return nil
    }

    /// Step 5 for several words: a name made of known words, each word's `name` entry before
    /// its `word` entry, found exactly or by inflection (REQ-WF-5, D-248).
    ///
    /// Each word's entries come in step 1's order for the word as typed (D-277). It needs no key
    /// list, so it is built also when the list failed to load (D-278).
    ///
    /// - Parameters:
    ///   - typed: The query as typed.
    ///   - words: Its words as typed.
    /// - Returns: The composed entry, or nil.
    /// - Throws: `DictionaryReadError` when the dictionary cannot be read.
    private func name(of typed: String, words: [String]) async throws(DictionaryReadError)
        -> Entry?
    {
        var parts: [Entry] = []
        for word in words {
            let entries = try await exact.entries(for: word)
            let known =
                entries.first { $0.kind == .name } ?? entries.first { $0.kind == .word }
            if let known {
                parts.append(known)
            } else if let derived = try await inflection(of: word) {
                parts.append(derived)
            } else {
                return nil
            }
        }
        return WordForms.name(spelling: typed, parts: parts)
    }
}
