import Foundation
import PronounceKit

/// Makes an entry for each word that stands only inside entries of several words (REQ-MRG-12,
/// D-401).
///
/// A search for one word looks only at whole keys, so *Daario*, which the dictionary had only in
/// *Daario Naharis*, went to the small model.
internal struct InnerWords {
    /// One longer entry a word stands in.
    private struct Holder {
        /// The longer entry.
        let entry: Entry

        /// The word as it writes it.
        let word: String

        /// The word's part of its first pronunciation.
        let sound: AmericanIPA

        /// The longer entry's first American pronunciation.
        let whole: Pronunciation

        /// The rank of that pronunciation's best source (P-SRC).
        let rank: Int
    }

    /// The name lists.
    internal let names: NameLists

    /// What is known beyond the entries: the list of an AI answer, since a word of a brand's name
    /// is a brand's too (REQ-CAT-1), and the answers for the list `headwords` (D-446).
    internal let evidence: CategoryEvidence

    /// The words of a spelling, split at spaces, without the punctuation at their ends.
    ///
    /// - Parameter spelling: The spelling.
    /// - Returns: The words, each as written.
    private static func words(of spelling: String) -> [String] {
        spelling.split(whereSeparator: \.isWhitespace)
            .map { String($0).trimmingCharacters(in: .punctuationCharacters) }
    }

    /// The words of an entry of several words, each with its part of the entry's first
    /// pronunciation; none when the two do not have as many words.
    ///
    /// - Parameter entry: The entry.
    /// - Returns: The words made of letters and apostrophes that have a sound of their own.
    private static func holders(in entry: Entry) -> [Holder] {
        let words = words(of: entry.spelling)
        guard words.count > 1,
            let whole = entry.pronunciations.first(where: \.language.isAmericanEnglish),
            let ipa = whole.americanIPA, ipa.syllableCounts.count == words.count
        else {
            return []
        }
        let rank = whole.sources.compactMap { PipelineConstants.sourceProfiles[$0]?.rank }.min()
        return words.enumerated().compactMap { index, word in
            guard word.allSatisfy({ $0.isLetter || SpellingKeys.isApostrophe($0) }),
                let sound = ipa.word(at: index)
            else {
                return nil
            }
            return Holder(
                entry: entry, word: word, sound: sound, whole: whole, rank: rank ?? Int.max)
        }
    }

    /// Whether step 3 of the lookup builds a word from an entry of a source other than the AI
    /// answers, so that it needs no entry (D-423): *women's*, of the Women's Ordination
    /// Conference, comes from *women*.
    ///
    /// - Parameters:
    ///   - word: The word as written.
    ///   - bySpelling: Every entry, by its spelling's search key, in `sort` order.
    /// - Returns: True when it does.
    private static func isBuilt(_ word: String, from bySpelling: [String: [Entry]]) -> Bool {
        let bases = InflectionBase.candidates(of: word).map { base in
            let entries = bySpelling[SpellingKeys.searchKey(base.text)] ?? []
            let places = EntryOrder.places(of: entries, typed: base.text)
            return (base: base, entries: places.map { entries[$0] })
        }
        return WordForms.inflection(of: word, bases: bases, skippingGeneratedOnly: true).entry
            != nil
    }

    /// The word's kind and context, from the longer entry's: a `name` for a name or a person;
    /// for an AI answer its list's kind, else a `word` for a word or a topic; and otherwise the
    /// longer entry's kind, with the series of a `fiction` entry and no other context.
    ///
    /// - Parameter entry: The longer entry.
    /// - Returns: The kind and the context.
    private func kind(from entry: Entry) -> (kind: EntryKind, context: String) {
        switch entry.kind {
        case .name, .person:
            (.name, "")

        case .word, .topic:
            (listKind(of: entry) ?? .word, "")

        case .fiction:
            (.fiction, entry.context)

        default:
            (entry.kind, "")
        }
    }

    /// The kind the list of an AI-only `word` gives it.
    ///
    /// - Parameter entry: The entry.
    /// - Returns: The kind, or nil.
    private func listKind(of entry: Entry) -> EntryKind? {
        entry.kind == .word && entry.isGeneratedOnly
            ? evidence.lists[ExactText(SpellingKeys.mergeKey(entry.spelling))]?.kind : nil
    }

    /// The new entries.
    ///
    /// - Parameters:
    ///   - entries: The entries whose words are looked at, in `sort` order.
    ///   - others: The other entries, whose words have an entry already.
    /// - Returns: The drafts of the words no entry has, in key order.
    /// - Throws: `PipelineError.mergeFailed` for an entry that breaks a rule.
    internal func drafts(from entries: [Entry], beside others: [Entry]) throws(PipelineError)
        -> [EntryDraft]
    {
        var known: Set<String> = []
        // D-526: the actor Wu Jing has the letters of *Wujing*, a word of *Sha Wujing*, and is no
        // entry of that word.
        for entry in others + entries where !evidence.isKnownPerson(entry) {
            known.formUnion(EntryKey.keys(of: entry).map(\.key))
        }
        var holders: [String: [Holder]] = [:]
        // D-495: a well-known person whom only the AI says gives no word, or the names' own answers
        // would get a second sound from it, now and then before their own.
        for entry in entries where !evidence.isKnownPerson(entry) {
            for holder in Self.holders(in: entry) {
                let key = SpellingKeys.searchKey(holder.word)
                if key.count >= PipelineConstants.shortestInnerWord, !known.contains(key) {
                    holders[key, default: []].append(holder)
                }
            }
        }
        let bySpelling = Dictionary(grouping: others + entries) { entry in
            SpellingKeys.searchKey(entry.spelling)
        }
        var drafts: [EntryDraft] = []
        for (_, group) in holders.sorted(by: { $0.key.precedesInCodePoints($1.key) })
        where !group.contains(where: { Self.isBuilt($0.word, from: bySpelling) }) {
            drafts.append(try draft(of: group))
        }
        return drafts
    }

    /// Gives each word cut out of a longer name the kind and the series that name ends with,
    /// unless an answer of the category pass is about the word itself (REQ-MRG-12, D-423):
    /// *Umbridge* is from Harry Potter once *Dolores Umbridge* is.
    ///
    /// - Parameters:
    ///   - outcome: What the category step made.
    ///   - answers: The accepted answers.
    /// - Throws: `PipelineError.mergeFailed` for an entry that breaks a rule.
    internal func settle(_ outcome: inout CategoryOutcome, answers: CategoryAnswers)
        throws(PipelineError)
    {
        let longerNames = Set(outcome.drafts.compactMap(\.longerName))
        var longer: [ExactText: [Entry]] = [:]
        for draft in outcome.drafts {
            let key = ExactText(draft.entryID.mergeKey)
            if longerNames.contains(key) {
                longer[key, default: []].append(draft.entry)
            }
        }
        for index in outcome.drafts.indices {
            let draft = outcome.drafts[index]
            guard let name = draft.longerName, answers.spelling(draft.entryID.mergeKey) == nil,
                let main = outcome.kinds[name]?.first,
                let entry = longer[name]?.first(where: { $0.kind == main })
            else {
                continue
            }
            let (kind, context) = kind(from: entry)
            guard kind != .word, kind != draft.entryID.kind || context != draft.entryID.context
            else {
                continue
            }
            outcome.drafts[index].entryID = EntryID(
                mergeKey: draft.entryID.mergeKey, kind: kind, context: context)
            try outcome.drafts[index].rebuild(names: names)
            outcome.kinds[ExactText(draft.entryID.mergeKey)] = [kind]
        }
    }

    /// The entry of a word: its sounds in every longer entry, joined as any entry's are, with
    /// the kind and the detail of the one whose source ranks highest, the first in `sort` order
    /// of those.
    ///
    /// - Parameter holders: The longer entries it stands in, in `sort` order, at least one.
    /// - Returns: The draft.
    /// - Throws: `PipelineError.mergeFailed` for an entry that breaks a rule.
    private func draft(of holders: [Holder]) throws(PipelineError) -> EntryDraft {
        let main = holders.min { $0.rank < $1.rank } ?? holders[0]
        let (kind, context) = kind(from: main.entry)
        var units: [MergeUnit] = []
        for holder in holders {
            let isMain = ExactText(holder.entry.spelling) == ExactText(main.entry.spelling)
            for source in holder.whole.sources {
                guard let profile = PipelineConstants.sourceProfiles[source] else {
                    continue
                }
                units.append(
                    MergeUnit(
                        source: source,
                        // P-CONF-5: a part's pronunciation is less certain than the whole's.
                        profile: SourceProfile(
                            rank: profile.rank,
                            family: profile.family,
                            isCaseAware: profile.isCaseAware,
                            confidence: profile.confidence * WordForms.compositionConfidence
                        ),
                        spelling: holder.word,
                        detail: isMain
                            ? PipelineConstants.innerWordDetail + main.entry.spelling : nil,
                        reference: holder.whole.references.first { $0.source == source }?.text,
                        pronunciation: RecordPronunciation(ipa: holder.sound.text),
                        identity: .american(holder.sound)
                    ))
            }
        }
        let entryID = EntryID(
            mergeKey: SpellingKeys.mergeKey(main.word), kind: kind, context: context)
        var draft = try EntryDraft(entryID: entryID, units: units, names: names)
        draft.longerName = ExactText(SpellingKeys.mergeKey(main.entry.spelling))
        draft.isInHeadwordsOnly = holders.allSatisfy { holder in
            holder.entry.isGeneratedOnly
                && evidence.headwordAnswers.contains(SpellingKeys.searchKey(holder.entry.spelling))
        }
        return draft
    }
}
