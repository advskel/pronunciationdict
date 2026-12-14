import PronounceKit

/// Decides word or name for the records of sources without capitals (REQ-IMP-5, D-101, D-114).
///
/// It decides from the case-aware records, AmEPD's person-name rows, and the name lists only,
/// never from a row it decides itself, so the order records arrive in cannot change the result.
internal struct WordOrName: Sendable {
    /// The kinds, `word` and `name` only, that case-aware records give each merge key.
    private var caseAwareKinds: [String: Set<EntryKind>] = [:]

    /// The pronunciations that the records which are not decided give each `word` and `name`
    /// entry.
    private var settled: [EntryID: Set<PronunciationIdentity>] = [:]

    /// The name lists.
    private let names: NameLists

    /// Starts with no evidence.
    ///
    /// - Parameter names: The name lists.
    internal init(names: NameLists) {
        self.names = names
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

    /// Takes in the evidence of a record that is not decided here.
    ///
    /// - Parameters:
    ///   - record: The record.
    ///   - profile: Its source's profile.
    ///   - identities: The identity of each of its pronunciations.
    internal mutating func learn(
        from record: Record, profile: SourceProfile, identities: [PronunciationIdentity]
    ) {
        guard record.kind == .word || record.kind == .name else {
            return
        }
        let mergeKey = SpellingKeys.mergeKey(record.spelling)
        if profile.isCaseAware {
            caseAwareKinds[mergeKey, default: []].insert(record.kind)
        }
        let entryID = EntryID(mergeKey: mergeKey, kind: record.kind, context: "")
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
        let kinds = caseAwareKinds[mergeKey] ?? []
        let isName =
            kinds == [.name] || (names.ranks(of: spelling) != nil && !kinds.contains(.word))
        return identities.map { _ in [isName ? .name : .word] }
    }
}
