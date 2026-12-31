import PronounceKit
import PronounceStore

/// The places, keys, and search-key rows of the merged entries (`05` §5).
extension Merger {
    /// What the review asks of the lists.
    internal var reviewFacts: ReviewFacts {
        ReviewFacts(
            names: names,
            wordRanks: wordRanks,
            placePopulations: placePopulations,
            evaluation: evaluation
        )
    }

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
    ///   - own: The key.
    ///   - popularity: The key's popularity.
    ///   - origin: What gave the entries.
    /// - Returns: True when it does.
    private func lists(_ entry: Entry, key own: EntryKey, popularity: Int, origin: KeyOrigin)
        -> Bool
    {
        let key = own.key
        guard entry.isGeneratedOnly, !origin.sourced.contains(key) else {
            return true
        }
        if wordRanks[key] == nil, origin.rare.contains(SpellingKeys.searchKey(entry.spelling)) {
            return false
        }
        // D-525: a well-known person's name, with which slips are compared; the numbered title of
        // another is found by the text index alone.
        if evidence.isKnownPerson(entry) {
            return own.isFromSpelling
        }
        return entry.kind != .name || popularity >= PipelineConstants.listedNamePopularity
    }

    /// Gives sorted entries their places, keys, and search-key rows (REQ-IDX-1 to -5).
    ///
    /// - Parameters:
    ///   - people: The entries, in `sort` order, with the further spellings of some people.
    ///   - origin: What gave the entries.
    ///   - leading: The spelling of the meaning that the review puts first, by search key.
    /// - Returns: The merge's result.
    internal func index(
        _ people: SamePeopleStep.Outcome, origin: KeyOrigin, leading: [String: String]
    ) -> MergeResult {
        var indexed: [IndexedEntry] = []
        var rows: [String: SearchKeyRow] = [:]
        var rivals: [String: DisplayRivals] = [:]
        for (sort, entry) in people.entries.enumerated() {
            let covered = people.covered[sort] ?? []
            var keys = keys(of: entry, further: people.further[sort] ?? [])
                .filter { $0.isFromSpelling || !covered.contains($0.key) }
            if let title = people.titles[sort] {
                keys.removeAll { $0.key == SpellingKeys.searchKey(title) }
                keys.append(
                    EntryKey(
                        key: SpellingKeys.searchKey(title), isFromSpelling: false, text: title))
            }
            indexed.append(IndexedEntry(entry: entry, sort: sort, keys: keys.map(\.key)))
            let plain = Popularity.figure(of: entry, names: names, wordRanks: wordRanks)
            for key in keys {
                let figure = max(plain, fame.figure(of: key, from: entry) ?? plain)
                let choice = DisplayText(key: key.key, leading: leading[key.key])
                var display = rows[key.key]?.display ?? key.text
                // D-525, D-531: of a person and a name that only the AI gives, the better known.
                switch rivals[key.key, default: DisplayRivals()].weigh(entry, figure: figure) {
                case .taken:
                    display = key.text

                case .kept:
                    break

                case .undecided:
                    display = choice.best(for: key, of: entry, over: display)
                }
                let popularity = max(rows[key.key]?.popularity ?? figure, figure)
                let isListed =
                    rows[key.key]?.isListed == true
                    || (!key.isAlias
                        && lists(entry, key: key, popularity: popularity, origin: origin))
                rows[key.key] = SearchKeyRow(
                    key: key.key, popularity: popularity, display: display, isListed: isListed)
            }
        }
        let searchKeys = rows.values.sorted { $0.key.precedesInCodePoints($1.key) }
        return MergeResult(entries: indexed, searchKeys: searchKeys)
    }

    /// Every key of an entry, each once (REQ-IDX-1).
    ///
    /// - Parameters:
    ///   - entry: The entry.
    ///   - spellings: The further spellings that find a person (REQ-MRG-15).
    /// - Returns: The keys.
    private func keys(of entry: Entry, further spellings: [String]) -> [EntryKey] {
        var keys =
            EntryKey.keys(of: entry) + EntryKey.fortKeys(of: entry)
            + EntryKey.stateKeys(of: entry, towns: placePopulations)
        let shown = entry.context.isEmpty ? entry.spelling : entry.context
        for key in spellings.map(SpellingKeys.searchKey)
        where !keys.contains(where: { $0.key == key }) {
            keys.append(EntryKey(key: key, isFromSpelling: false, text: shown, isAlias: true))
        }
        return keys
    }
}
