import PronounceKit

/// Decides word or name for the records of sources without capitals (REQ-IMP-5, D-101, D-114),
/// and confirms Misaki gold's, Moby's, and Wiktionary's names against the name lists first
/// (D-131, D-144, D-180, D-223).
///
/// It decides from the records it does not decide itself and from the name lists only, never
/// from a row it decides, so the order records arrive in cannot change the result. Those
/// records are the case-aware ones and AmEPD's person-name rows, which count as case-aware
/// `name` records (D-225).
internal struct WordOrName: Sendable {
    /// The pronunciations each `word` and `name` entry has from records that are not decided.
    ///
    /// An entry exists for this type only when it is here.
    private var settled: [EntryID: Set<PronunciationIdentity>] = [:]

    /// The `word` and `name` entries of each merge key that are in `settled`.
    private var entries: [ExactText: Set<EntryID>] = [:]

    /// The name lists.
    private let names: NameLists

    /// The spellings Wiktionary gives as given names or surnames (D-144).
    private let personalNames: Set<String>

    /// Starts with no evidence.
    ///
    /// - Parameters:
    ///   - names: The name lists.
    ///   - personalNames: The spellings Wiktionary gives as given names or surnames (D-144).
    internal init(names: NameLists, personalNames: Set<String>) {
        self.names = names
        self.personalNames = personalNames
    }

    /// Whether a record's kind is decided here: a `word` from a source without capitals.
    ///
    /// A `name` from AmEPD is not decided again (D-99).
    ///
    /// - Parameters:
    ///   - record: The record.
    ///   - profile: Its source's profile.
    /// - Returns: True when this type decides its kind.
    internal static func decides(_ record: Record, profile: SourceProfile) -> Bool {
        !profile.isCaseAware && record.kind == .word
    }

    /// The kind a record that is not decided here enters the merge with (D-131).
    ///
    /// It is the record's own kind, except that a `name` from Misaki gold stays one only when a
    /// name list has its spelling, looked up as D-108 says, and so does one from Moby (D-180).
    /// Otherwise it is a `word`, which keeps the record's spelling with its capitals: D-102
    /// makes every capitalized key of gold a name, *Moscow* and *American* among them. A
    /// Wiktionary proper noun stays a `name` when a name list has it or Wiktionary gives it as a
    /// given name or surname (D-144), but never one written in capitals only: *NATO*, *CIA*, and
    /// *IKEA* are words, as D-102 makes Misaki gold's (D-223).
    ///
    /// - Parameters:
    ///   - record: The record.
    ///   - source: Its source.
    /// - Returns: The kind of the entry the record joins.
    internal func confirmedKind(of record: Record, source: SourceCode) -> EntryKind {
        guard record.kind == .name else {
            return record.kind
        }
        if source == PipelineConstants.wiktionary, SpellingForm.hasOnlyCapitals(record.spelling) {
            // D-223: the Census has the letters of many initialisms (*USA*, *CIA*).
            return .word
        }
        guard names.ranks(of: record.spelling) == nil else {
            return .name
        }
        switch source {
        case PipelineConstants.misakiGold, PipelineConstants.moby:
            // D-180: Moby's capitalized headwords are confirmed as Misaki gold's are.
            return .word

        case PipelineConstants.wiktionary:
            // D-144: Wiktionary's own given names and surnames confirm a proper noun too.
            return personalNames.contains(record.spelling) ? .name : .word

        default:
            return record.kind
        }
    }

    /// Takes in the evidence of records that are not decided here and make one entry.
    ///
    /// A Wiktionary record that enters as a `word` without an American pronunciation is no
    /// evidence: Wiktionary lists obscure small-letter forms of real names with only a foreign
    /// pronunciation, such as the German *mann* (D-145, D-201). One that enters as a `name`
    /// still is, so *Derrida* keeps its entry.
    ///
    /// - Parameters:
    ///   - entryID: The entry the records join, with its confirmed kind (D-131) and its form of
    ///     spelling (D-189, D-227).
    ///   - records: The records.
    internal mutating func learn(entryID: EntryID, records: [RecordUnits]) {
        guard !entryID.kind.allowsContext else {
            return
        }
        for record in records {
            let isForeignOnly = record.americanSounds.isEmpty
            if entryID.kind == .word, record.source == PipelineConstants.wiktionary, isForeignOnly {
                continue
            }
            settled[entryID, default: []].formUnion(record.units.map(\.identity))
            entries[ExactText(entryID.mergeKey), default: []].insert(entryID)
        }
    }

    /// The entries a pronunciation of a decided record joins (REQ-IMP-5, D-189, D-225, D-227).
    ///
    /// It joins every `word` and `name` entry of its merge key that has an equal pronunciation
    /// (REQ-MRG-2), one set apart for its capitals or accents among them. When none has, it
    /// joins the main `word` entry and the main `name` entry, both when both exist (D-225);
    /// when neither exists, it is a `name` if a name list has the spelling and a `word`
    /// otherwise (D-108). It never joins an entry in capitals only that has no equal one.
    ///
    /// - Parameter unit: One pronunciation of a `word` record from a source without capitals.
    /// - Returns: The entries, at least one.
    internal func entries(for unit: MergeUnit) -> [EntryID] {
        let mergeKey = SpellingKeys.mergeKey(unit.spelling)
        let known = entries[ExactText(mergeKey)] ?? []
        // REQ-MRG-2, D-215: equal by the same-sound test, as the entry would join them.
        let equal = known.filter { entryID in
            settled[entryID]?.contains { $0.isSameSound(as: unit.identity) } == true
        }
        guard equal.isEmpty else {
            return Array(equal)
        }
        // A record spelled with an accent goes with the entry of that accent, when there is one.
        let accented = SpellingForm(
            accents: SpellingForm.accents(of: unit.spelling), isCapitalsOnly: false)
        let form = known.contains { $0.form == accented } ? accented : .main
        let existing = [EntryKind.word, .name]
            .map { EntryID(mergeKey: mergeKey, kind: $0, context: "", form: form) }
            .filter(known.contains)
        guard existing.isEmpty else {
            return existing
        }
        let kind: EntryKind = names.ranks(of: unit.spelling) == nil ? .word : .name
        return [EntryID(mergeKey: mergeKey, kind: kind, context: "")]
    }
}
