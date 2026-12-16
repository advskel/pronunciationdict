import PronounceKit

/// Decides word or name for the records of sources without capitals (REQ-IMP-5, D-101, D-114),
/// and confirms Misaki gold's names against the name lists first (D-131).
///
/// It decides from the case-aware records, AmEPD's person-name rows, and the name lists only,
/// never from a row it decides itself, so the order records arrive in cannot change the result.
internal struct WordOrName: Sendable {
    /// The kinds, `word` and `name` only, that case-aware records give each merge key.
    private var caseAwareKinds: [ExactText: Set<EntryKind>] = [:]

    /// The pronunciations that the records which are not decided give each `word` and `name`
    /// entry.
    private var settled: [EntryID: Set<PronunciationIdentity>] = [:]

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
    /// given name or surname (D-144).
    ///
    /// - Parameters:
    ///   - record: The record.
    ///   - source: Its source.
    /// - Returns: The kind of the entry the record joins.
    internal func confirmedKind(of record: Record, source: SourceCode) -> EntryKind {
        guard record.kind == .name, names.ranks(of: record.spelling) == nil else {
            return record.kind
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

    /// Takes in the evidence of a record that is not decided here.
    ///
    /// - Parameters:
    ///   - entryID: The entry the record joins, with its confirmed kind (D-131).
    ///   - profile: Its source's profile.
    ///   - identities: The identity of each of its pronunciations.
    internal mutating func learn(
        entryID: EntryID, profile: SourceProfile, identities: [PronunciationIdentity]
    ) {
        guard entryID.kind == .word || entryID.kind == .name else {
            return
        }
        if profile.isCaseAware {
            caseAwareKinds[ExactText(entryID.mergeKey), default: []].insert(entryID.kind)
        }
        settled[entryID, default: []].formUnion(identities)
    }

    /// The kinds each pronunciation of a decided record joins.
    ///
    /// When both a `word` and a `name` entry exist, each pronunciation joins every one that
    /// has an equal pronunciation, or the `word` entry if neither has. Otherwise the record is
    /// a `name` when a case-aware source has the spelling only as a name, or when a name list
    /// has it and no case-aware source has it as a word; else a `word` (REQ-IMP-5, D-108).
    ///
    /// - Parameters:
    ///   - spelling: The record's spelling.
    ///   - identities: The identity of each of its pronunciations.
    /// - Returns: The kinds each pronunciation joins, in order.
    internal func kinds(
        spelling: String, identities: [PronunciationIdentity]
    ) -> [[EntryKind]] {
        let mergeKey = SpellingKeys.mergeKey(spelling)
        let word = settled[EntryID(mergeKey: mergeKey, kind: .word, context: "")]
        let name = settled[EntryID(mergeKey: mergeKey, kind: .name, context: "")]
        if let word, let name {
            return identities.map { identity in
                let joined = [(EntryKind.word, word), (.name, name)].filter { pair in
                    pair.1.contains(identity)
                }
                return joined.isEmpty ? [.word] : joined.map(\.0)
            }
        }
        let kinds = caseAwareKinds[ExactText(mergeKey)] ?? []
        let isName =
            kinds == [.name] || (names.ranks(of: spelling) != nil && !kinds.contains(.word))
        return identities.map { _ in [isName ? .name : .word] }
    }
}
