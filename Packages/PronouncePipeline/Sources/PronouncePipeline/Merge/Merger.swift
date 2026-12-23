import PronounceKit
import PronounceStore

/// Merges every source's records into one set of entries, the same way whatever order they
/// arrive in (`05` §4, §5, REQ-PIPE-2).
///
/// It discards nothing (D-7) but what the drop list names (REQ-MRG-10, D-188), the possessives
/// the lookup answers without an entry (REQ-MRG-11, D-400), and the original-language
/// pronunciations of an entry without an American one, which A-8 leaves out and the report
/// counts (D-150).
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

    /// The population of each US place the Census list has, by its context, "<Name>, <State>",
    /// which orders places of one spelling (D-362); empty when the build has no such list.
    internal var placePopulations: [ExactText: Int] = [:]

    /// The accepted answers of the category pass (REQ-CAT-2).
    internal var categories = CategoryAnswers.empty

    /// The accepted answers of the review's list `senses` (REQ-REV-3).
    internal var senses = SenseAnswers.empty

    /// The accepted answers of the review's lists `order`, `say`, and `looks` (REQ-REV-12).
    internal var reviewed = ReviewInputs.empty

    /// The evaluation set, whose same-spelling words are the review's hidden lines (REQ-REV-2).
    internal var evaluation: [EvaluationItem] = []

    /// What the category step knows beyond the entries (REQ-CAT-1, REQ-CAT-3).
    internal var evidence = CategoryEvidence()

    /// Orders entries by kind (P-ENT-1), then spelling, one in small letters before one with a
    /// capital, then context, in code-point order: the order of entries whose kinds have one
    /// place among their spelling's (REQ-IDX-3, D-114, D-429).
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
            // REQ-IDX-3, D-429: a word in small letters before one with a capital.
            let capitals = [first, second].map { SpellingForm.hasCapital($0.spelling) }
            return capitals[0] == capitals[1]
                ? first.spelling.precedesInCodePoints(second.spelling) : capitals[1]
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
            var units: [MergeUnit] = []
            // D-360: each unit keeps its place in the record.
            for (position, pronunciation) in record.pronunciations.enumerated() {
                units.append(
                    MergeUnit(
                        source: sourced.source,
                        profile: profile,
                        spelling: record.spelling,
                        detail: record.detail,
                        reference: record.reference,
                        pronunciation: pronunciation,
                        identity: try PronunciationIdentity.of(
                            pronunciation, source: sourced.source),
                        position: position
                    ))
            }
            return RecordUnits(
                spelling: record.spelling, source: sourced.source, profile: profile, units: units)
        } catch {
            throw .mergeFailed(spelling: record.spelling, reason: "\(error)")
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
        let kept = Self.withoutHiddenPlaces(records)
        var placed = try place(kept)
        // REQ-MRG-10, D-208: after records are placed, before pronunciations are joined.
        let dropped = try DropMatcher.apply(drops, to: &placed)
        var drafts: [EntryDraft] = []
        var originalsLeftOut = 0
        for (entryID, units) in placed {
            guard units.contains(where: \.pronunciation.language.isAmericanEnglish) else {
                // A-8, D-150: an original joins only an entry with an American pronunciation.
                originalsLeftOut += Set(units.map(\.identity)).count
                continue
            }
            drafts.append(try EntryDraft(entryID: entryID, units: units, names: names))
        }
        let forms = drafts.map(\.entryID.form)
        drafts.sort { Self.sorts($0.entry, $1.entry) }
        // REQ-MRG-11, D-400: the lookup answers these from the entries that stay.
        let possessives = PossessiveFilter.leftOut(
            among: drafts.map(\.entry), keeping: Set(evidence.possessiveBrands.keys))
        drafts = drafts.indices.filter { !possessives.contains($0) }.map { drafts[$0] }
        // REQ-MRG-12, D-401.
        let inner = InnerWords(names: names, lists: evidence.lists)
        let innerWords = try inner.drafts(from: drafts.map(\.entry))
        let every = drafts + innerWords
        // D-398: no kind changes a figure, so the figures are known before the category step.
        let popularity = Popularity.figures(of: every, names: names, wordRanks: wordRanks)
        var outcome = try categorized(every, popularity: popularity)
        try inner.settle(&outcome, answers: categories)
        let controls = CategoryControls(
            ordinaryWords: evidence.ordinaryWords,
            popular: Popularity.mostPopular(popularity),
            imported: Set(every.map(\.entryID))
        )
        .lines(from: outcome)
        // REQ-REV-4: last, so that everything before it sees one word.
        let review = try SenseStep(
            answers: senses,
            headwords: evidence.headwords,
            popularity: popularity,
            evaluation: evaluation,
            names: names
        )
        .apply(to: &outcome.drafts)
        var result = try reviewed(outcome, popularity: popularity)
        result.review = review
        result.originalsLeftOut = originalsLeftOut
        result.dropped = dropped
        result.capitalsApart = forms.count(where: \.isCapitalsOnly)
        result.accentsApart = forms.count { !$0.accents.isEmpty }
        result.generatedPlacesLeftOut = records.count - kept.count
        result.possessivesLeftOut = possessives.count
        result.innerWords = innerWords.count
        result.questions = outcome.questions
        result.controls = controls
        result.categoryCounts = outcome.counts
        return result
    }

    /// Puts the entries in order, applies the review of every spelling to them, and indexes what
    /// they become (REQ-IDX-3, REQ-REV-12).
    ///
    /// - Parameters:
    ///   - outcome: What the category step and the senses made.
    ///   - popularity: The figures of their search keys.
    /// - Returns: The merge's result, with what the review is still to be asked.
    /// - Throws: `PipelineError.mergeFailed` for two entries alike (REQ-ENT-2).
    private func reviewed(_ outcome: CategoryOutcome, popularity: [String: Int])
        throws(PipelineError) -> MergeResult
    {
        let step = ReviewStep(
            inputs: reviewed,
            popularity: popularity,
            facts: ReviewFacts(
                names: names,
                wordRanks: wordRanks,
                placePopulations: placePopulations,
                evaluation: evaluation
            )
        )
        // The descriptions that a source confirms or corrects (REQ-REV-9) are put in before this
        // step, whose lines show them, and once more after it, since a fix can bring one back.
        var spellings = step.apply(to: try sorted(outcome))
        var result = index(spellings.entries)
        spellings.entries = []
        result.spellings = spellings
        return result
    }

    /// Gives every entry its kind (REQ-CAT-1).
    ///
    /// - Parameters:
    ///   - drafts: The entries.
    ///   - popularity: The figures of their search keys.
    /// - Returns: The entries with their kinds, and what is still to be asked.
    /// - Throws: `PipelineError.mergeFailed` for an entry that breaks a rule.
    private func categorized(_ drafts: [EntryDraft], popularity: [String: Int])
        throws(PipelineError) -> CategoryOutcome
    {
        let step = CategoryStep(
            answers: categories,
            evidence: evidence,
            names: names,
            popularity: popularity,
            popular: Popularity.mostPopular(popularity),
            wordRanks: wordRanks
        )
        return try step.apply(to: drafts)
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
            // D-423: an AI answer's series has the name the category pass gives it.
            let isListedFiction =
                sourced.source == PipelineConstants.generated && record.kind == .fiction
            let entryID = EntryID(
                mergeKey: SpellingKeys.mergeKey(record.spelling),
                kind: decider.confirmedKind(of: record, source: sourced.source),
                context: isListedFiction
                    ? categories.seriesName(of: record.context) : record.context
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

    /// Gives sorted entries their places, keys, and search-key rows (REQ-IDX-1 to -5).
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
                // REQ-IDX-5, D-404: a key is listed unless all its entries are names that only
                // the AI answers give, and it is not popular (D-407).
                let isListed =
                    rows[key.key]?.isListed == true || entry.kind != .name || !entry.isGeneratedOnly
                    || popularity >= PipelineConstants.listedNamePopularity
                rows[key.key] = SearchKeyRow(
                    key: key.key, popularity: popularity, display: display, isListed: isListed)
            }
        }
        let searchKeys = rows.values.sorted { $0.key.precedesInCodePoints($1.key) }
        return MergeResult(entries: indexed, searchKeys: searchKeys)
    }
}
