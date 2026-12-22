import PronounceKit

/// Sets apart the records of one merge key, kind, and context that are another word than the
/// rest: an accented spelling (D-227) and a word in capitals only (D-189, D-207), each when it
/// shares no American pronunciation with the plain, small-letter one.
///
/// The records are those whose entry needs no deciding (REQ-IMP-5). Every test looks at all of
/// them at once, so the order they arrive in never matters (REQ-PIPE-2).
internal enum SpellingsApart {
    /// Splits the records of one merge key, kind, and context into the entries they make.
    ///
    /// A specific entry is one thing, named by its context (REQ-ENT-2), so only a `word` and a
    /// `name` are split by accents, and only a `word` by capitals.
    ///
    /// - Parameters:
    ///   - records: The records, in any order.
    ///   - kind: Their kind, as the merge confirmed it (D-131).
    /// - Returns: The records of each form of spelling; the main entry's form is `.main`.
    internal static func forms(
        of records: [RecordUnits], kind: EntryKind
    ) -> [SpellingForm: [RecordUnits]] {
        guard !kind.allowsContext else {
            return [.main: records]
        }
        var forms: [SpellingForm: [RecordUnits]] = [:]
        for (accents, members) in byAccents(records) {
            let apart = kind == .word ? capitalsApart(among: members) : []
            for (index, member) in members.enumerated() {
                let form = SpellingForm(accents: accents, isCapitalsOnly: apart.contains(index))
                forms[form, default: []].append(member)
            }
        }
        return forms
    }

    /// Groups records by their accents: each accented spelling that shares no American
    /// pronunciation with the plain ones stands apart, and the others join them (D-227).
    ///
    /// A side without an American pronunciation is not tested, and without a plain spelling
    /// there is nothing to stand apart from.
    ///
    /// - Parameter records: The records of one merge key, kind, and context.
    /// - Returns: The records of each group; the plain group's accents are no text.
    private static func byAccents(_ records: [RecordUnits]) -> [String: [RecordUnits]] {
        let plain = ""
        let spelled = Dictionary(grouping: records) { SpellingForm.accents(of: $0.spelling) }
        let plainSounds = sounds(of: spelled[plain] ?? [])
        var groups: [String: [RecordUnits]] = [:]
        for (accents, members) in spelled {
            let own = sounds(of: members)
            let isApart =
                accents != plain && !own.isEmpty && !plainSounds.isEmpty
                && !PronunciationIdentity.shareSound(own, plainSounds)
            groups[isApart ? accents : plain, default: []] += members
        }
        return groups
    }

    /// The `word` records in capitals only that stand apart from the small-letter word
    /// (D-189, D-207).
    ///
    /// Each is tested on its own against the records spelled without a capital letter: it
    /// stands apart when it has an American pronunciation and none of them is the same as one
    /// of theirs (REQ-MRG-2). All of them join after all when the rest would not be spelled in
    /// small letters (*AWOL*), so two entries never share a spelling.
    ///
    /// - Parameter records: The records of one `word` entry with the same accents.
    /// - Returns: The places in `records` of those that stand apart.
    private static func capitalsApart(among records: [RecordUnits]) -> Set<Int> {
        let caseAware = records.indices.filter { records[$0].profile.isCaseAware }
        let small = caseAware.filter { !SpellingForm.hasCapital(records[$0].spelling) }
        let smallSounds = sounds(of: small.map { records[$0] })
        guard !smallSounds.isEmpty else {
            return []
        }
        let apart = Set(
            caseAware.filter { index in
                let own = records[index].americanSounds
                return SpellingForm.isCapitalsOnly(records[index].spelling) && !own.isEmpty
                    && !PronunciationIdentity.shareSound(own, smallSounds)
            })
        let rest = records.indices.filter { !apart.contains($0) }.flatMap { records[$0].units }
        // D-207: only an entry that will be spelled in small letters is stood apart from.
        return EntryBuilder.isSpelledInSmallLetters(rest) ? apart : []
    }

    /// The American pronunciations of records, which are compared by REQ-MRG-2's test (D-215).
    ///
    /// - Parameter records: The records.
    /// - Returns: Their identities.
    private static func sounds(of records: [RecordUnits]) -> Set<PronunciationIdentity> {
        records.reduce(into: []) { sounds, record in sounds.formUnion(record.americanSounds) }
    }
}
