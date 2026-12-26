import PronounceKit
import PronounceStore

/// What a rare name, which only the AI answers give, does to the lookup: the words offered above
/// it (REQ-FLOW-3, D-497), and no plural or past tense (REQ-WF-1, D-504).
extension Lookup {
    /// Whether an entry is a `name` that only the AI answers give, not the table of pinyin.
    ///
    /// - Parameter entry: The entry.
    /// - Returns: True when it is.
    private static func isOnlyFromAI(_ entry: Entry) -> Bool {
        entry.kind == .name && entry.isGeneratedOnly && entry.pinyinPronunciation == nil
    }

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
        guard !SpellingKeys.endsInPossessive(typed), entries.contains(where: Self.isOnlyFromAI),
            let matcher = await matcher(), !matcher.contains(key: SpellingKeys.searchKey(base))
        else {
            return entries
        }
        return entries.filter { !Self.isOnlyFromAI($0) }
    }

    /// The much more common words and names that a name typed whole may have been meant as, when
    /// only the AI answers give it: "Did you mean *William*?" above *Wiliam* (P-SRCH-13).
    ///
    /// - Parameters:
    ///   - typed: The query as typed, one word.
    ///   - entries: Its entries.
    /// - Returns: Their display texts, best first; none when a source gives the name, or nothing
    ///   near it is so much more common.
    /// - Throws: `DictionaryReadError` when the dictionary cannot be read.
    internal func commonNeighbors(of typed: String, entries: [Entry])
        async throws(DictionaryReadError) -> [String]
    {
        guard entries.allSatisfy(Self.isOnlyFromAI), let matcher = await matcher(),
            let popularity = try await reader.popularity(ofKey: SpellingKeys.searchKey(typed))
        else {
            return []
        }
        return matcher.commonNeighbors(of: typed, popularity: popularity).map(\.text)
    }
}
