import PronounceKit
import PronounceStore

/// The words offered above a rare name that may be a slip (REQ-FLOW-3, D-497).
extension Lookup {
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
        let isRareName = entries.allSatisfy { entry in
            entry.kind == .name && entry.isGeneratedOnly && entry.pinyinPronunciation == nil
        }
        guard isRareName, let matcher = await matcher(),
            let popularity = try await reader.popularity(ofKey: SpellingKeys.searchKey(typed))
        else {
            return []
        }
        return matcher.commonNeighbors(of: typed, popularity: popularity).map(\.text)
    }
}
