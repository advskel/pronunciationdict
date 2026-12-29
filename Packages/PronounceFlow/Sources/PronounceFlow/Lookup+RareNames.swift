import PronounceKit
import PronounceStore

/// What a rare name, which only the AI answers give, does to the lookup: the words offered above
/// it (REQ-FLOW-3, D-497), as above a form that step 3 built (D-513), and no plural or past tense
/// (REQ-WF-1, D-504).
extension Lookup {
    /// The entries that step 3 may build a form from (REQ-WF-1, D-504): *siences* is a slip in
    /// *sciences*, not the plural of the rare name *Sience*.
    ///
    /// - Parameters:
    ///   - entries: The entries of a base.
    ///   - base: The base as typed.
    ///   - typed: The query as typed.
    /// - Returns: The entries without the names that only the AI answers give, when the key list
    ///   lacks the base; all of them for a typed possessive, which is no slip (D-413), and when
    ///   the list failed to load.
    internal func withoutRareNames(_ entries: [Entry], base: String, typed: String) async
        -> [Entry]
    {
        guard !SpellingKeys.endsInPossessive(typed), entries.contains(where: \.isNameFromAIAlone),
            let matcher = await matcher(), !matcher.contains(key: SpellingKeys.searchKey(base))
        else {
            return entries
        }
        return entries.filter { !$0.isNameFromAIAlone }
    }

    /// The much more common words and names that a name typed whole may have been meant as, when
    /// only the AI answers give it: "Did you mean *William*?" above *Wiliam* (P-SRCH-13).
    ///
    /// - Parameters:
    ///   - typed: The query as typed, one word.
    ///   - entries: Its entries.
    /// - Returns: Their display texts, best first; none when a source gives the name, when it is
    ///   typed with an accent, as no slip is (D-521), or when nothing near it is so much more
    ///   common.
    /// - Throws: `DictionaryReadError` when the dictionary cannot be read.
    internal func commonNeighbors(of typed: String, entries: [Entry])
        async throws(DictionaryReadError) -> [String]
    {
        guard entries.allSatisfy(\.isNameFromAIAlone),
            SpellingKeys.withoutAccents(typed) == typed, let matcher = await matcher(),
            let popularity = try await reader.popularity(ofKey: SpellingKeys.searchKey(typed))
        else {
            return []
        }
        let near = try await withoutWholeNames(
            matcher.commonNeighbors(of: typed, popularity: popularity), matcher: matcher)
        return matcher.offered(near).map(\.text)
    }

    /// Matches without the people whose whole name has several words: *Karlmarks*, a name of one
    /// word, is no slip in *Karl Marx* (P-SRCH-13, D-525).
    ///
    /// - Parameters:
    ///   - matches: The matches, best first.
    ///   - matcher: The matcher that gave them.
    /// - Returns: The others, in the same order.
    /// - Throws: `DictionaryReadError` when the dictionary cannot be read.
    private func withoutWholeNames(_ matches: [KeyMatch], matcher: KeyMatcher)
        async throws(DictionaryReadError) -> [KeyMatch]
    {
        var kept: [KeyMatch] = []
        for match in matches {
            let isPerson =
                match.text.contains(" ")
                ? try await reader.entries(forKey: matcher.key(of: match))
                    .allSatisfy { $0.kind == .person || $0.isNameFromAIAlone } : false
            if !isPerson {
                kept.append(match)
            }
        }
        return kept
    }

    /// The much more common words and names that a word may have been meant as for which step 3
    /// built a form: "Did you mean *James*?" above "jaes", the plural of *Jae* (REQ-FLOW-3, D-513).
    ///
    /// - Parameters:
    ///   - typed: The query as typed, one word.
    ///   - turnedDown: The texts left out (D-285).
    /// - Returns: Their display texts, best first; none for a typed possessive, which is no slip
    ///   (D-413), none that is a base of the query, and none without the key list.
    /// - Throws: `DictionaryReadError` when the dictionary cannot be read.
    internal func meantInstead(of typed: String, turnedDown: Set<String>)
        async throws(DictionaryReadError) -> [String]
    {
        guard !SpellingKeys.endsInPossessive(typed), let matcher = await matcher() else {
            return []
        }
        // The query's own bases are no more popular than this, so none of them is offered.
        var known = 0
        for base in InflectionBase.candidates(of: typed) {
            let key = SpellingKeys.searchKey(base.text)
            known = max(known, try await reader.popularity(ofKey: key) ?? 0)
        }
        let near = try await withoutWholeNames(
            matcher.commonNeighbors(of: typed, popularity: known), matcher: matcher)
        return matcher.offered(near)
            .filter { !turnedDown.contains($0.text) }
            .map(\.text)
    }
}
