import PronounceKit
import PronounceStore

/// The places, keys, and search-key rows of the merged entries (`05` §5).
extension Merger {
    /// The search keys whose AI answers were made for the list `headwords` alone: the answers'
    /// own, and those of the words cut out of them (REQ-IDX-5, REQ-MRG-12, D-446).
    ///
    /// - Parameter drafts: The entries.
    /// - Returns: The keys.
    internal func rareKeys(in drafts: [EntryDraft]) -> Set<String> {
        let inner = drafts.filter(\.isInHeadwordsOnly)
            .map { SpellingKeys.searchKey($0.entry.spelling) }
        return evidence.headwordAnswers.union(inner)
    }

    /// Whether an entry puts a key of its own into the key list in memory (REQ-IDX-5, D-404).
    ///
    /// One that a source other than the AI answers gives always does. Of the others, a `name` does
    /// from P-SRCH-11's popularity (D-407), and one whose answer was made for the list
    /// `headwords`, of whatever kind, only when the word frequency list has the key (D-446).
    ///
    /// - Parameters:
    ///   - entry: The entry.
    ///   - key: The search key.
    ///   - popularity: The key's popularity.
    ///   - rare: The search keys whose AI answers were made for the list `headwords` alone.
    /// - Returns: True when it does.
    private func lists(_ entry: Entry, key: String, popularity: Int, rare: Set<String>) -> Bool {
        guard entry.isGeneratedOnly else {
            return true
        }
        if wordRanks[key] == nil, rare.contains(SpellingKeys.searchKey(entry.spelling)) {
            return false
        }
        return entry.kind != .name || popularity >= PipelineConstants.listedNamePopularity
    }

    /// Gives sorted entries their places, keys, and search-key rows (REQ-IDX-1 to -5).
    ///
    /// - Parameters:
    ///   - entries: The entries, in `sort` order.
    ///   - rare: The search keys whose AI answers were made for the list `headwords` alone.
    /// - Returns: The merge's result.
    internal func index(_ entries: [Entry], rare: Set<String>) -> MergeResult {
        var indexed: [IndexedEntry] = []
        var rows: [String: SearchKeyRow] = [:]
        for (sort, entry) in entries.enumerated() {
            let keys = EntryKey.keys(of: entry)
            indexed.append(IndexedEntry(entry: entry, sort: sort, keys: keys.map(\.key)))
            let figure = Popularity.figure(of: entry, names: names, wordRanks: wordRanks)
            for key in keys {
                let own = key.isFromSpelling ? entry.spelling : entry.context
                var display = rows[key.key]?.display ?? own
                // REQ-IDX-4, D-226, D-238: the text spelled as the key, else the plainest one,
                // else a name's over a possessive; of equals, the first in sort order.
                let isName = key.isFromSpelling && entry.kind == .name
                if DisplayText.isBetter(own, than: display, key: key.key, isName: isName) {
                    display = own
                }
                // D-302: when the context gives the key too, it is weighed as well.
                if key.isFromSpelling, !entry.context.isEmpty,
                    SpellingKeys.searchKey(entry.context) == key.key,
                    DisplayText.isBetter(entry.context, than: display, key: key.key, isName: false)
                {
                    display = entry.context
                }
                let popularity = max(rows[key.key]?.popularity ?? figure, figure)
                let isListed =
                    rows[key.key]?.isListed == true
                    || lists(entry, key: key.key, popularity: popularity, rare: rare)
                rows[key.key] = SearchKeyRow(
                    key: key.key, popularity: popularity, display: display, isListed: isListed)
            }
        }
        let searchKeys = rows.values.sorted { $0.key.precedesInCodePoints($1.key) }
        return MergeResult(entries: indexed, searchKeys: searchKeys)
    }
}
