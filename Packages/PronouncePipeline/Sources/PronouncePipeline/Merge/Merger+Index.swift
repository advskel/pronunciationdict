import PronounceKit
import PronounceStore

/// The places, keys, and search-key rows of the merged entries (`05` §5).
extension Merger {
    /// What gave the entries, as far as the key list asks (REQ-IDX-5).
    ///
    /// The words cut out of an answer for the list `headwords` are as rare as it (REQ-MRG-12).
    ///
    /// - Parameters:
    ///   - drafts: The entries as the merge made them.
    ///   - entries: The entries before the review of every spelling.
    /// - Returns: The keys.
    internal func origin(of drafts: [EntryDraft], before entries: [Entry]) -> KeyOrigin {
        let inner = drafts.filter(\.isInHeadwordsOnly)
            .map { SpellingKeys.searchKey($0.entry.spelling) }
        let given = entries.filter { !$0.isGeneratedOnly }
        return KeyOrigin(
            rare: evidence.headwordAnswers.union(inner),
            sourced: Set(given.flatMap { EntryKey.keys(of: $0).map(\.key) })
        )
    }

    /// Whether an entry puts a key of its own into the key list in memory (REQ-IDX-5, D-404).
    ///
    /// One that a source other than the AI answers gives always does, also when the review put
    /// another pronunciation in the place of the source's (REQ-REV-15). Of the others, a `name`
    /// does from P-SRCH-11's popularity (D-407), and one whose answer was made for the list
    /// `headwords`, of whatever kind, only when the word frequency list has the key (D-446).
    ///
    /// - Parameters:
    ///   - entry: The entry.
    ///   - key: The search key.
    ///   - popularity: The key's popularity.
    ///   - origin: What gave the entries.
    /// - Returns: True when it does.
    private func lists(_ entry: Entry, key: String, popularity: Int, origin: KeyOrigin) -> Bool {
        guard entry.isGeneratedOnly, !origin.sourced.contains(key) else {
            return true
        }
        if wordRanks[key] == nil, origin.rare.contains(SpellingKeys.searchKey(entry.spelling)) {
            return false
        }
        // D-495: a well-known person's whole name is found while typing by the text index, and
        // stays out of the list in memory, as a rare name does.
        if evidence.isKnownPerson(entry) {
            return false
        }
        return entry.kind != .name || popularity >= PipelineConstants.listedNamePopularity
    }

    /// Gives sorted entries their places, keys, and search-key rows (REQ-IDX-1 to -5).
    ///
    /// - Parameters:
    ///   - entries: The entries, in `sort` order.
    ///   - origin: What gave the entries.
    ///   - leading: The spelling of the meaning that the review puts first, by search key.
    /// - Returns: The merge's result.
    internal func index(_ entries: [Entry], origin: KeyOrigin, leading: [String: String])
        -> MergeResult
    {
        var indexed: [IndexedEntry] = []
        var rows: [String: SearchKeyRow] = [:]
        for (sort, entry) in entries.enumerated() {
            let keys =
                EntryKey.keys(of: entry) + EntryKey.fortKeys(of: entry)
                + EntryKey.stateKeys(of: entry, towns: placePopulations)
            indexed.append(IndexedEntry(entry: entry, sort: sort, keys: keys.map(\.key)))
            let figure = Popularity.figure(of: entry, names: names, wordRanks: wordRanks)
            for key in keys {
                let own = key.text
                // REQ-IDX-4: the text in the form of the meaning that the review puts first
                // (D-457), else the one spelled as the key, else the plainest one, else a name's
                // over a possessive; of equals, the first in sort order (D-226, D-238).
                let choice = DisplayText(key: key.key, leading: leading[key.key])
                var display = rows[key.key]?.display ?? own
                let isName = key.isFromSpelling && entry.kind == .name
                if choice.isBetter(own, than: display, isName: isName) {
                    display = own
                }
                // D-302: when the context gives the key too, it is weighed as well.
                if key.isFromSpelling, !entry.context.isEmpty,
                    SpellingKeys.searchKey(entry.context) == key.key,
                    choice.isBetter(entry.context, than: display, isName: false)
                {
                    display = entry.context
                }
                let popularity = max(rows[key.key]?.popularity ?? figure, figure)
                let isListed =
                    rows[key.key]?.isListed == true
                    || (!key.isAlias
                        && lists(entry, key: key.key, popularity: popularity, origin: origin))
                rows[key.key] = SearchKeyRow(
                    key: key.key, popularity: popularity, display: display, isListed: isListed)
            }
        }
        let searchKeys = rows.values.sorted { $0.key.precedesInCodePoints($1.key) }
        return MergeResult(entries: indexed, searchKeys: searchKeys)
    }
}
