import Foundation
import PronounceKit
import PronounceStore

/// The lookup of a submitted query, steps 1 to 5 of `07` §1: the exact entries, the full-text
/// match on its words, an inflection, typo correction, and composition, in that order; the
/// first step that gives a result ends it (REQ-FLOW-3, A-10, D-247).
internal struct Lookup: Sendable {
    /// Where the entries come from.
    private let reader: any EntryReading

    /// The key list, which steps 2, 4, and 5 wait for (D-249).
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

    /// Looks a query up.
    ///
    /// - Parameters:
    ///   - query: What the user submitted.
    ///   - correcting: False after "Search instead": nothing is corrected, and step 4 only
    ///     offers "Did you mean" (REQ-FLOW-6, D-249).
    ///   - turnedDown: The correction turned down, left out of "Did you mean" (D-249).
    /// - Returns: What the lookup gives.
    /// - Throws: `DictionaryReadError` when the dictionary cannot be read.
    internal func outcome(for query: String, correcting: Bool, turnedDown: String?)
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
        // Step 3 (REQ-WF-1 to -3).
        if words.count == 1, let derived = try await inflection(of: typed) {
            return LookupOutcome(entries: [derived], correction: nil, didYouMean: [])
        }
        // Step 4 (REQ-SRCH-4): it ends the lookup only when it corrects automatically.
        var didYouMean: [String] = []
        if let matcher = await keyList?.finished()?.matcher {
            let matches = matcher.correctionMatches(
                of: typed,
                count: FlowConstants.didYouMeanCount + 1,
                skipping: turnedDown.map { [$0] } ?? [])
            if correcting, let correction = matcher.automaticCorrection(in: matches) {
                let entries = try await exact.entries(
                    forKey: matcher.key(of: correction), typed: correction.text)
                if !entries.isEmpty {
                    return LookupOutcome(
                        entries: entries,
                        correction: SearchCorrection(shown: correction.text, typed: typed),
                        didYouMean: [])
                }
            }
            didYouMean = matches.prefix(FlowConstants.didYouMeanCount).map(\.text)
        }
        // Step 5 (REQ-WF-4 to -6).
        let composed =
            words.count == 1
            ? try await compound(of: typed)
            : try await name(of: typed, words: words)
        return LookupOutcome(
            entries: composed.map { [$0] } ?? [], correction: nil, didYouMean: didYouMean)
    }

    /// Step 2's second try: each word that is not a key takes its best whole-key match, and the
    /// full-text match runs once more (REQ-FLOW-5, D-249).
    ///
    /// - Parameters:
    ///   - typed: The query as typed.
    ///   - words: Its words as typed.
    /// - Returns: The corrected result, or nil when nothing changed or nothing matched.
    /// - Throws: `DictionaryReadError` when the dictionary cannot be read.
    private func correctingEachWord(_ typed: String, words: [String])
        async throws(DictionaryReadError) -> LookupOutcome?
    {
        guard let matcher = await keyList?.finished()?.matcher else {
            return nil
        }
        var changed = false
        var corrected: [String] = []
        for word in words {
            if !matcher.contains(key: SpellingKeys.searchKey(word)),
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
        let shown = corrected.joined(separator: " ")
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
    /// The bases are tried in
    /// D-244's order, every one for a `word` entry before any for a `name` entry; a base's
    /// entries come in step 1's order (D-248).
    ///
    /// - Parameter typed: The query as typed.
    /// - Returns: The derived entry, or nil.
    /// - Throws: `DictionaryReadError` when the dictionary cannot be read.
    private func inflection(of typed: String) async throws(DictionaryReadError) -> Entry? {
        var basesRead: [(base: InflectionBase, entries: [Entry])] = []
        for base in InflectionBase.candidates(of: typed) {
            basesRead.append((base, try await exact.entries(for: base.text)))
        }
        for kind in [EntryKind.word, .name] {
            for (base, entries) in basesRead {
                guard let entry = entries.first(where: { $0.kind == kind }),
                    let derived = WordForms.inflection(
                        spelling: typed, base: entry, ending: base.ending)
                else {
                    continue
                }
                return derived
            }
        }
        return nil
    }

    /// Step 5 for one word: a compound of two `word` entries, split by D-246 (REQ-WF-4).
    ///
    /// - Parameter typed: The query as typed.
    /// - Returns: The composed entry, or nil.
    /// - Throws: `DictionaryReadError` when the dictionary cannot be read.
    private func compound(of typed: String) async throws(DictionaryReadError) -> Entry? {
        let key = SpellingKeys.searchKey(typed)
        let matcher = await keyList?.finished()?.matcher
        var popularities: [String: Int] = [:]
        if matcher == nil {
            // Without the key list, each part's popularity is read (REQ-READ-6).
            let shortest = FlowConstants.shortestCompoundPart
            let characters = Array(key)
            if characters.count >= shortest + shortest {
                for place in shortest...(characters.count - shortest) {
                    for part in [String(characters[..<place]), String(characters[place...])] {
                        let rows = try await reader.searchKeys(startingWith: part, limit: 1)
                        if let row = rows.first(where: { $0.key == part }) {
                            popularities[part] = row.popularity
                        }
                    }
                }
            }
        }
        let splits = CompoundSplit.ranked(of: key) { part in
            matcher.map { $0.popularity(ofKey: part) } ?? popularities[part]
        }
        for split in splits {
            let first = try await exact.entries(for: split.first).first { $0.kind == .word }
            let second = try await exact.entries(for: split.second).first { $0.kind == .word }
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
