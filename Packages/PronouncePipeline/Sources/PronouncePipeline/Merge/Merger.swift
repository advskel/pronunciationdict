import PronounceKit

/// Merges every source's records into one set of entries, the same way whatever order they
/// arrive in (`05` §4, §5, REQ-PIPE-2).
///
/// It discards nothing (D-7) but what the drop list names (REQ-MRG-10, D-188), the possessives
/// the lookup answers without an entry (REQ-MRG-11), misspellings (REQ-MRG-17), and the originals
/// of an entry without an American pronunciation, which A-8 leaves out (D-150).
///
/// Every choice among records is made by rank and then by code point, and text is compared by
/// its scalars, so neither the order of the records nor a Dictionary's order shows in the result
/// (R1-45, R1-46, R1-47).
internal struct Merger: Sendable {
    /// The entries made of the records, with what was left out on the way.
    private struct Drafted {
        /// The entries.
        var drafts: [EntryDraft] = []

        /// The pronunciations the drop list removed.
        let dropped: [DroppedPronunciation]

        /// How many originals have no entry with an American pronunciation.
        var originalsLeftOut = 0

        /// How many AI place answers were left out.
        let placesLeftOut: Int

        /// How many AI answers for names that nobody ever wrote were left out.
        let unwrittenLeftOut: Int

        /// The drop list's rows for Chinese names, still to be applied (D-487).
        let lateDrops: LateDrops
    }

    /// The name lists (A-9, D-96).
    internal let names: NameLists

    /// The word frequency ranks, by search key; wordfreq's English list (D-115).
    internal let wordRanks: [String: Int]

    /// The spellings Wiktionary gives as given names or surnames, which confirm its proper
    /// nouns as names (D-144).
    internal var personalNames: Set<String> = []

    /// Where the names come from, as Wiktionary's English entries say (D-475).
    internal var nameOrigins = NameOrigins.unknown

    /// The names that Wiktionary only reconstructs, which nobody ever wrote (D-521).
    internal var reconstructedNames: Set<ExactText> = []

    /// The drop list, whose pronunciations the merge removes (REQ-MRG-10, D-188).
    internal var drops = DropList.empty

    /// The entries to be taken as Chinese names (REQ-MRG-14).
    internal var chineseNames = ChineseNames.empty

    /// The words whose main sounds are set by hand (REQ-MRG-18).
    internal var mainSounds = MainSounds.empty

    /// The spellings that are only a misspelling of another word (REQ-MRG-17).
    internal var misspellings = Misspellings.empty

    /// The population of each US place the Census list has, by its context, "<Name>, <State>",
    /// which orders places of one spelling (D-362); empty when the build has no such list.
    internal var placePopulations: [ExactText: Int] = [:]

    /// The accepted answers of the category pass (REQ-CAT-2).
    internal var categories = CategoryAnswers.empty

    /// The accepted answers of the review's list `senses` (REQ-REV-3).
    internal var senses = SenseAnswers.empty

    /// The accepted answers about the descriptions the AI wrote (REQ-REV-9).
    internal var descriptions = DescriptionAnswers.empty

    /// The accepted answers of the review's lists `order`, `say`, and `looks` (REQ-REV-12).
    internal var reviewed = ReviewInputs.empty

    /// How well known the people are (REQ-IDX-2, D-525).
    internal var fame = Fame.empty

    /// The people whom the app has under two spellings (REQ-MRG-15).
    internal var samePeople = SamePeopleStep(people: .empty, facts: [:])

    /// The titles of the English articles about Wikidata's people, by name (REQ-MRG-16).
    internal var articlesOfPeople: [ExactText: String] = [:]

    /// Which well-known people are spelled as their articles are (D-537).
    internal var spellingsOfPeople = ArticleSpelling.nobody

    /// Wikidata's native spellings that two reviewers struck out (REQ-REV-16), beside those of the
    /// answers above, for a merge without the answers.
    internal var struckOut: Set<String> = []

    /// The evaluation set, whose same-spelling words are the review's hidden lines (REQ-REV-2).
    internal var evaluation: [EvaluationItem] = []

    /// What the category step knows beyond the entries (REQ-CAT-1, REQ-CAT-3).
    internal var evidence = CategoryEvidence()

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
    internal static func units(of sourced: SourcedRecord) throws(PipelineError) -> RecordUnits {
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
        let drafted = try drafts(of: records)
        var drafts = EntryPlace.inOrder(drafted.drafts)
        let forms = drafts.map(\.entryID.form)
        // D-470: these are added at the end, so that they change nothing of the others.
        let added = drafts.filter(isAdded)
        drafts.removeAll(where: isAdded)
        // REQ-MRG-17: before anything is built from an entry or counted.
        var misspelled = misspellings.remove(from: &drafts, names: names)
        // REQ-MRG-11, D-400: the lookup answers these from the entries that stay.
        let possessives = PossessiveFilter.leftOut(
            among: drafts.map(\.entry), keeping: Set(evidence.possessiveBrands.keys))
        drafts = drafts.indices.filter { !possessives.contains($0) }.map { drafts[$0] }
        // REQ-MRG-12, D-401.
        let inner = InnerWords(names: names, evidence: evidence)
        var innerWords = try inner.drafts(from: drafts.map(\.entry), beside: [])
        misspelled += misspellings.remove(from: &innerWords, names: names)
        let every = drafts + innerWords
        let addedWords = try inner.drafts(from: added.map(\.entry), beside: every.map(\.entry))
        // D-398: no kind changes a figure, so they are known before the category step.
        let popularity = figures(of: every + added + addedWords)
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
        try add(added + addedWords, to: &outcome.drafts)
        let placer = try nativePlacer(of: records)
        try addNativeForms(of: placer, to: &outcome.drafts)
        var result = try reviewed(
            outcome, popularity: popularity, drops: drafted.lateDrops, natives: placer)
        result.review = review
        result.originalsLeftOut = drafted.originalsLeftOut
        result.dropped = drafted.dropped + result.dropped
        result.generatedPlacesLeftOut = drafted.placesLeftOut
        result.unwrittenNamesLeftOut = drafted.unwrittenLeftOut
        result.capitalsApart = forms.count(where: \.isCapitalsOnly)
        result.accentsApart = forms.count { !$0.accents.isEmpty }
        result.possessivesLeftOut = possessives.count
        result.innerWords = innerWords.count + addedWords.count
        result.questions = outcome.questions
        result.controls = controls
        result.categoryCounts = outcome.counts
        return misspellings.finding(misspelled + result.misspellings, in: result)
    }

    /// Places records in entries, leaves out what the drop list names, and joins the pronunciations
    /// (REQ-MRG-1, REQ-MRG-10).
    ///
    /// - Parameter records: Every source's records.
    /// - Returns: The entries, in no order, with what was left out.
    /// - Throws: `PipelineError`, as `merge(_:)` does.
    private func drafts(of records: [SourcedRecord]) throws(PipelineError) -> Drafted {
        let native = records.count(where: \.isNativeForm)
        let unwritten = records.count(where: isUnwritten)
        let kept = Self.withoutHiddenPlaces(
            records.filter { !$0.isNativeForm && !isUnwritten($0) })
        var placed = try place(kept)
        let late = LateDrops(drops, names: LateDrops.names(in: records))
        // REQ-MRG-10, D-208: after records are placed, before pronunciations are joined.
        var drafted = Drafted(
            dropped: try DropMatcher.apply(late.rest(of: drops), to: &placed),
            placesLeftOut: records.count - native - unwritten - kept.count,
            unwrittenLeftOut: unwritten,
            lateDrops: late
        )
        for (entryID, units) in placed {
            guard units.contains(where: \.pronunciation.language.isAmericanEnglish) else {
                // A-8, D-150: an original joins only an entry with an American pronunciation.
                drafted.originalsLeftOut += Set(units.map(\.identity)).count
                continue
            }
            drafted.drafts.append(try EntryDraft(entryID: entryID, units: units, names: names))
        }
        return drafted
    }

    /// Puts the entries in order, applies the review to them, and gives what they become their keys
    /// (REQ-IDX-3, REQ-REV-12).
    ///
    /// The descriptions that a source confirms or corrects are put in before the review of every
    /// spelling, whose lines show them, and once more after it, since a fix can bring one back.
    ///
    /// - Parameters:
    ///   - outcome: What the category step and the senses made.
    ///   - popularity: The figures of their search keys.
    ///   - drops: The drop list's rows for Chinese names.
    ///   - natives: The native forms, for the names that the review adds.
    /// - Returns: The merge's result, with what the review is still to be asked.
    /// - Throws: `PipelineError.mergeFailed` for an entry that breaks a rule or two alike
    ///   (REQ-ENT-2).
    private func reviewed(
        _ outcome: CategoryOutcome,
        popularity: [String: Int],
        drops: LateDrops,
        natives: NativePlacer
    ) throws(PipelineError) -> MergeResult {
        var entries = try sorted(outcome)
        let origin = origin(of: outcome.drafts, before: entries)
        let descriptionStep = DescriptionStep(
            answers: descriptions, looks: reviewed.looks, popularity: popularity)
        let described = try descriptionStep.apply(to: &entries)
        var inputs = reviewed
        inputs.worldNames = inputs.worldNames.written(
            as: outcome.drafts.filter(\.isAddedName).map(\.entry.spelling))
        // D-492: the review's answers name a sound by the text it had before.
        var cuts = PartedCuts()
        let known = cuts.parted(entries)
        var spellings = ReviewStep(
            inputs: inputs,
            popularity: popularity,
            facts: reviewFacts,
            ordinaryWords: evidence.ordinaryWords,
            phraseWords: PhraseWords(known),
            evidence: evidence
        )
        .apply(to: known)
        spellings.entries = cuts.restored(spellings.entries)
        let later = try descriptionStep.apply(to: &spellings.entries)
        let misspelled = misspellings.remove(from: &spellings.entries, names: names)
        var accents = AccentStep(
            drafts: outcome.drafts, entries: spellings.entries, names: names)
        // REQ-MRG-13: after the review, which knows the names by the forms they had before.
        let told = try settlingNativeForms(
            of: natives, in: spellings.entries, drafts: outcome.drafts, accents: accents)
        // REQ-IPA-11: last, since the review's answers name a sound as their lines showed it.
        let written = try Self.withLettersApart(told.entries)
        // REQ-MRG-14: after the review, whose answers name the sounds that were there before.
        var pinyin = PinyinStep(list: chineseNames, names: names, drops: drops)
        let said = try mainSounds.apply(to: try pinyin.apply(to: written))
        // REQ-MRG-8, D-508, D-512: the last that changes an entry, which answers know by spelling.
        // REQ-MRG-15: after the review too, for the same reason.
        // REQ-MRG-16: then the whole names, with the sounds that the sources have by then.
        let joined = wholeNames.apply(to: try samePeople.apply(to: try accents.apply(to: said)))
        var result = index(
            joined, origin: origin, leading: accents.respelled(spellings.leading))
        result.accents = accents.changes
        result.misspellings = misspelled
        result.nativesLeftOut = told.leftOut
        result.pinyin = pinyin.counts
        result.dropped = pinyin.drops.dropped
        spellings.entries = []
        result.descriptions = described.followed(by: later)
        result.spellings = spellings
        result.natives = NativeReview(
            entries: written,
            answers: reviewed.natives,
            looks: reviewed.looks,
            popularity: popularity
        )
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
            var units = try Self.units(of: sourced)
            let record = sourced.record
            if reviewed.worldNames.contains(record, source: sourced.source) {
                units = units.addingName()
            }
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
                // REQ-IMP-5, D-470: a name that is only added says nothing of the spelling.
                let telling = members.filter { !$0.units.allSatisfy(\.isAddedName) }
                if !telling.isEmpty {
                    decider.learn(entryID: entryID, records: telling)
                }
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
}
