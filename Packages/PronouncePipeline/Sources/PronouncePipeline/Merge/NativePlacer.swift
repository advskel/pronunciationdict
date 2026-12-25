import PronounceKit

/// Gives the names already in the dictionary the native forms that Wiktionary's sections of other
/// languages and Wikidata have for them (D-475, REQ-MRG-13).
///
/// They join by search key and make no entry: *Nguyễn* of the Vietnamese section is the native form
/// of *Nguyen*. They say nothing of how the entry is spelled or said in English.
internal struct NativePlacer {
    /// The forms of each search key.
    private let forms: [String: [MergeUnit]]

    /// What the English Wiktionary says of where the names come from.
    private let origins: NameOrigins

    /// Takes in the records of native forms.
    ///
    /// - Parameters:
    ///   - records: The records, each with its pronunciations as units.
    ///   - origins: Where the names come from.
    ///   - struckOut: Wikidata's spellings that two reviewers found wrong, by
    ///     `NativeSubject.identity(of:)` (REQ-REV-16).
    internal init(records: [RecordUnits], origins: NameOrigins, struckOut: Set<String>) {
        var placed: [String: [MergeUnit]] = [:]
        for record in records {
            let kept = record.units.filter { unit in
                guard unit.source == PipelineConstants.wikidata,
                    let written = unit.pronunciation.written
                else {
                    return true
                }
                let subject = NativeSubject(
                    language: unit.pronunciation.language.code, written: written.text)
                return !struckOut.contains(subject.identity(of: record.spelling))
            }
            placed[SpellingKeys.searchKey(record.spelling), default: []] += kept.map { given in
                var unit = given
                // The form changes neither the entry's spelling nor its order.
                unit.isBehind = true
                return unit
            }
        }
        forms = placed
        self.origins = origins
    }

    /// How many forms of an entry's spelling are not its own, its origin being another (D-475).
    ///
    /// - Parameter entryID: What makes it one entry.
    /// - Returns: The number.
    internal func refused(for entryID: EntryID) -> Int {
        guard entryID.kind == .name else {
            return 0
        }
        return (forms[SpellingKeys.searchKey(entryID.mergeKey)] ?? []).count
            - units(for: entryID).count
    }

    /// A name's pronunciations, those of a language it comes from marked (D-482).
    ///
    /// - Parameters:
    ///   - units: The pronunciations.
    ///   - entryID: What makes it one entry.
    /// - Returns: The pronunciations, in the same order.
    internal func marked(_ units: [MergeUnit], for entryID: EntryID) -> [MergeUnit] {
        let key = SpellingKeys.searchKey(entryID.mergeKey)
        return units.map { given in
            var unit = given
            let language = unit.pronunciation.language
            unit.isOfOrigin = !language.isAmericanEnglish && origins.name(language, forKey: key)
            return unit
        }
    }

    /// The native forms of an entry.
    ///
    /// - Parameter entryID: What makes it one entry.
    /// - Returns: The forms; none for an entry that is not a `name`.
    internal func units(for entryID: EntryID) -> [MergeUnit] {
        guard entryID.kind == .name else {
            return []
        }
        let key = SpellingKeys.searchKey(entryID.mergeKey)
        return (forms[key] ?? []).filter { unit in
            origins.allow(unit.pronunciation.language, forKey: key)
        }
    }
}
