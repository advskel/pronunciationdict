import PronounceKit
import PronounceStore

/// Merges every source's records into one set of entries, the same way whatever order they
/// arrive in, discarding nothing but the original-language pronunciations of an entry without an
/// American one, which A-8 leaves out and the report counts (`05` §4, §5, D-7, D-150,
/// REQ-PIPE-2).
///
/// Every choice among records is made by rank and then by code point, and text is compared by
/// its scalars, so neither the order of the records nor a Dictionary's order shows in the result
/// (R1-45, R1-46, R1-47).
internal struct Merger: Sendable {
    /// The name lists (A-9, D-96).
    internal let names: NameLists

    /// The word frequency ranks, by search key; wordfreq's English list (D-115).
    internal let wordRanks: [String: Int]

    /// The spellings Wiktionary gives as given names or surnames, which confirm its proper
    /// nouns as names (D-144).
    internal var personalNames: Set<String> = []

    /// Orders entries by kind (P-ENT-1), then spelling, then context, in code-point order
    /// (REQ-IDX-3, D-114).
    ///
    /// Spellings count as the same only when their scalars are, so that the order is one order
    /// for text that Swift's `==` would call equal (R1-47).
    ///
    /// - Parameters:
    ///   - first: One entry.
    ///   - second: Another.
    /// - Returns: True when `first` comes first.
    internal static func sorts(_ first: Entry, _ second: Entry) -> Bool {
        if first.kind != second.kind {
            return first.kind < second.kind
        }
        if ExactText(first.spelling) != ExactText(second.spelling) {
            return first.spelling.precedesInCodePoints(second.spelling)
        }
        return first.context.precedesInCodePoints(second.context)
    }

    /// The profile of a source (P-SRC).
    ///
    /// - Parameter source: The source.
    /// - Returns: Its profile.
    /// - Throws: `PipelineError.unrankedSource` for a source P-SRC does not list.
    private static func profile(of source: SourceCode) throws(PipelineError) -> SourceProfile {
        guard let profile = PipelineConstants.sourceProfiles[source] else {
            // R1-50: the codes named are P-SRC's, so the message names P-SRC, not the manifest.
            let known = PipelineConstants.sourceProfiles.keys.map(\.rawValue).sorted()
            throw .unrankedSource(code: source.rawValue, known: known)
        }
        return profile
    }

    /// Each pronunciation of a record as a unit, with its identity.
    ///
    /// - Parameter sourced: The record with its source.
    /// - Returns: One unit for each pronunciation, in order.
    /// - Throws: `PipelineError.unrankedSource` for a source P-SRC does not list, and
    ///   `.mergeFailed` for an American pronunciation that cannot be normalized in its form; one
    ///   that is not in its stored form fails later, when its entry is made (R1-54).
    private static func units(of sourced: SourcedRecord) throws(PipelineError) -> [MergeUnit] {
        let profile = try profile(of: sourced.source)
        let record = sourced.record
        do {
            return try record.pronunciations.map { pronunciation throws(IPAError) in
                MergeUnit(
                    source: sourced.source,
                    profile: profile,
                    spelling: record.spelling,
                    detail: record.detail,
                    reference: record.reference,
                    pronunciation: pronunciation,
                    identity: try PronunciationIdentity.of(pronunciation, source: sourced.source)
                )
            }
        } catch {
            throw .mergeFailed(spelling: record.spelling, reason: "\(error)")
        }
    }

    /// Merges records.
    ///
    /// - Parameter records: Every source's records, in any order.
    /// - Returns: The entries and the search-key rows.
    /// - Throws: `PipelineError.unrankedSource` for a source P-SRC does not list, and
    ///   `.mergeFailed` for a record or entry that breaks a rule.
    internal func merge(_ records: [SourcedRecord]) throws(PipelineError) -> MergeResult {
        var entries: [Entry] = []
        var originalsLeftOut = 0
        for (entryID, units) in try place(records) {
            guard units.contains(where: \.pronunciation.language.isAmericanEnglish) else {
                // A-8, D-150: an original joins only an entry with an American pronunciation.
                originalsLeftOut += Set(units.map(\.identity)).count
                continue
            }
            entries.append(try EntryBuilder.entry(entryID: entryID, units: units, names: names))
        }
        entries.sort(by: Self.sorts)
        var result = index(entries)
        result.originalsLeftOut = originalsLeftOut
        return result
    }

    /// Places each pronunciation of each record in the entry it joins (REQ-MRG-1, REQ-IMP-5).
    ///
    /// A Misaki gold `name` the name lists do not have is placed as a `word` (D-131), before
    /// the records of sources without capitals are decided, so that it counts as a word there.
    ///
    /// - Parameter records: The records.
    /// - Returns: The pronunciations of each entry.
    /// - Throws: `PipelineError` for an unranked source or an invalid pronunciation.
    private func place(_ records: [SourcedRecord]) throws(PipelineError) -> [EntryID: [MergeUnit]] {
        var decider = WordOrName(names: names, personalNames: personalNames)
        var decided: [(record: Record, units: [MergeUnit])] = []
        var placed: [EntryID: [MergeUnit]] = [:]
        for sourced in records {
            let units = try Self.units(of: sourced)
            let record = sourced.record
            let profile = try Self.profile(of: sourced.source)
            if WordOrName.decides(record, profile: profile) {
                decided.append((record, units))
                continue
            }
            let entryID = EntryID(
                mergeKey: SpellingKeys.mergeKey(record.spelling),
                kind: decider.confirmedKind(of: record, source: sourced.source),
                context: record.context
            )
            decider.learn(entryID: entryID, profile: profile, identities: units.map(\.identity))
            placed[entryID, default: []] += units
        }
        for (record, units) in decided {
            let kinds = decider.kinds(spelling: record.spelling, identities: units.map(\.identity))
            let mergeKey = SpellingKeys.mergeKey(record.spelling)
            for (unit, unitKinds) in zip(units, kinds) {
                for kind in unitKinds {
                    placed[EntryID(mergeKey: mergeKey, kind: kind, context: ""), default: []]
                        .append(unit)
                }
            }
        }
        return placed
    }

    /// Gives sorted entries their places, keys, and search-key rows (REQ-IDX-1 to -4).
    ///
    /// - Parameter entries: The entries, in `sort` order.
    /// - Returns: The merge's result.
    private func index(_ entries: [Entry]) -> MergeResult {
        var indexed: [IndexedEntry] = []
        var rows: [String: SearchKeyRow] = [:]
        for (sort, entry) in entries.enumerated() {
            let keys = EntryKey.keys(of: entry)
            indexed.append(IndexedEntry(entry: entry, sort: sort, keys: keys.map(\.key)))
            let figure = Popularity.figure(of: entry, names: names, wordRanks: wordRanks)
            for key in keys {
                // REQ-IDX-4: the first entry in sort order gives the display text.
                let own = key.isFromSpelling ? entry.spelling : entry.context
                let display = rows[key.key]?.display ?? own
                let popularity = max(rows[key.key]?.popularity ?? figure, figure)
                rows[key.key] = SearchKeyRow(key: key.key, popularity: popularity, display: display)
            }
        }
        let searchKeys = rows.values.sorted { $0.key.precedesInCodePoints($1.key) }
        return MergeResult(entries: indexed, searchKeys: searchKeys)
    }
}
