import PronounceKit
import PronounceStore

/// Merges every source's records into one set of entries, the same way whatever order they
/// arrive in (`05` §4, §5, REQ-PIPE-2).
///
/// It discards nothing (D-7) but what the drop list names (REQ-MRG-10, D-188) and the
/// original-language pronunciations of an entry without an American one, which A-8 leaves out
/// and the report counts (D-150).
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

    /// The drop list, whose pronunciations the merge removes (REQ-MRG-10, D-188).
    internal var drops = DropList.empty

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

    /// A record with each of its pronunciations as a unit, with its identity.
    ///
    /// - Parameter sourced: The record with its source.
    /// - Returns: The record's spelling and source, and one unit for each pronunciation, in
    ///   order.
    /// - Throws: `PipelineError.unrankedSource` for a source P-SRC does not list, and
    ///   `.mergeFailed` for an American pronunciation that cannot be normalized in its form; one
    ///   that is not in its stored form fails later, when its entry is made (R1-54).
    private static func units(of sourced: SourcedRecord) throws(PipelineError) -> RecordUnits {
        let profile = try profile(of: sourced.source)
        let record = sourced.record
        do {
            let units = try record.pronunciations.map { pronunciation throws(IPAError) in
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
            return RecordUnits(
                spelling: record.spelling, source: sourced.source, profile: profile, units: units)
        } catch {
            throw .mergeFailed(spelling: record.spelling, reason: "\(error)")
        }
    }

    /// Fails when two entries share a kind, a spelling, and a context (REQ-ENT-2, D-207).
    ///
    /// Such entries would be one to a reader and would have no order between them, so the
    /// build fails with the spelling instead of writing them.
    ///
    /// - Parameter entries: The entries, in `sort` order.
    /// - Throws: `PipelineError.mergeFailed` for the first two that share all three.
    internal static func checkDistinct(_ entries: [Entry]) throws(PipelineError) {
        for (first, second) in zip(entries, entries.dropFirst())
        where !sorts(first, second) && !sorts(second, first) {
            throw .mergeFailed(
                spelling: first.spelling,
                reason: "two \(first.kind.code) entries have this spelling and the context "
                    + "\"\(first.context)\" (REQ-ENT-2, D-207)")
        }
    }

    /// Merges records.
    ///
    /// - Parameter records: Every source's records, in any order.
    /// - Returns: The entries and the search-key rows.
    /// - Throws: `PipelineError.unrankedSource` for a source P-SRC does not list, `.mergeFailed`
    ///   for a record or entry that breaks a rule, and `.invalidRecord` for a row of the drop
    ///   list that matches nothing (REQ-MRG-10).
    internal func merge(_ records: [SourcedRecord]) throws(PipelineError) -> MergeResult {
        var placed = try place(records)
        // REQ-MRG-10, D-208: after records are placed, before pronunciations are joined.
        let dropped = try DropMatcher.apply(drops, to: &placed)
        var entries: [Entry] = []
        var made: [SpellingForm] = []
        var originalsLeftOut = 0
        for (entryID, units) in placed {
            guard units.contains(where: \.pronunciation.language.isAmericanEnglish) else {
                // A-8, D-150: an original joins only an entry with an American pronunciation.
                originalsLeftOut += Set(units.map(\.identity)).count
                continue
            }
            entries.append(try EntryBuilder.entry(entryID: entryID, units: units, names: names))
            made.append(entryID.form)
        }
        entries.sort(by: Self.sorts)
        try Self.checkDistinct(entries)
        var result = index(entries)
        result.originalsLeftOut = originalsLeftOut
        result.dropped = dropped
        result.capitalsApart = made.count(where: \.isCapitalsOnly)
        result.accentsApart = made.count { !$0.accents.isEmpty }
        return result
    }

    /// Places each pronunciation of each record in the entry it joins (REQ-MRG-1, REQ-IMP-5).
    ///
    /// The records whose entry needs no deciding are placed first: by merge key, kind, and
    /// context, a `name` from Misaki gold, Moby, or Wiktionary as the kind the name lists
    /// confirm (D-131, D-144, D-180, D-223), and then by form of spelling where a word in
    /// capitals only or an accented spelling stands apart (D-189, D-227). The `word` records
    /// of sources without capitals are decided last, from what the others made (REQ-IMP-5).
    ///
    /// - Parameter records: The records.
    /// - Returns: The pronunciations of each entry.
    /// - Throws: `PipelineError` for an unranked source or an invalid pronunciation.
    private func place(_ records: [SourcedRecord]) throws(PipelineError) -> [EntryID: [MergeUnit]] {
        var decider = WordOrName(names: names, personalNames: personalNames)
        var decided: [RecordUnits] = []
        var settled: [EntryID: [RecordUnits]] = [:]
        for sourced in records {
            let units = try Self.units(of: sourced)
            let record = sourced.record
            if WordOrName.decides(record, profile: units.profile) {
                decided.append(units)
                continue
            }
            let entryID = EntryID(
                mergeKey: SpellingKeys.mergeKey(record.spelling),
                kind: decider.confirmedKind(of: record, source: sourced.source),
                context: record.context
            )
            settled[entryID, default: []].append(units)
        }
        var placed: [EntryID: [MergeUnit]] = [:]
        for (main, group) in settled {
            for (form, members) in SpellingsApart.forms(of: group, kind: main.kind) {
                let entryID = main.with(form)
                decider.learn(entryID: entryID, records: members)
                placed[entryID] = members.flatMap(\.units)
            }
        }
        for unit in decided.flatMap(\.units) {
            for entryID in decider.entries(for: unit) {
                placed[entryID, default: []].append(unit)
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
                rows[key.key] = SearchKeyRow(key: key.key, popularity: popularity, display: display)
            }
        }
        let searchKeys = rows.values.sorted { $0.key.precedesInCodePoints($1.key) }
        return MergeResult(entries: indexed, searchKeys: searchKeys)
    }
}
