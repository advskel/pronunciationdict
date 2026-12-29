import PronounceKit

/// Gives the names already in the dictionary the native forms that Wiktionary's sections of other
/// languages and Wikidata have for them (D-475, REQ-MRG-13).
///
/// They join by search key and make no entry: *Nguyễn* of the Vietnamese section is the native form
/// of *Nguyen*. They say nothing of how the entry is spelled or said in English. A name that a mark
/// of its own sets apart takes only forms spelled as it is: *Alexi's* is no *Alexis*, and *Wojtyła*
/// no *Wojtyla* (D-521).
internal struct NativePlacer {
    /// The scripts whose romanization tells names apart by its marks.
    private static let eastAsianScripts: Set<String> = ["Hang", "Hani", "Hira", "Kana"]

    /// The letters that a last apostrophe and *s* are.
    private static let possessiveLetter: Character = "s"

    /// The forms of each search key.
    private let forms: [String: [MergeUnit]]

    /// What the English Wiktionary says of where the names come from.
    private let origins: NameOrigins

    /// How many of Wikidata's spellings two reviewers struck out (REQ-REV-16).
    internal let struckOutCount: Int

    /// Takes in the records of native forms.
    ///
    /// - Parameters:
    ///   - records: The records, each with its pronunciations as units.
    ///   - origins: Where the names come from.
    ///   - struckOut: Wikidata's spellings that two reviewers found wrong, by
    ///     `NativeSubject.identity(of:)` (REQ-REV-16).
    internal init(records: [RecordUnits], origins: NameOrigins, struckOut: Set<String>) {
        var placed: [String: [MergeUnit]] = [:]
        var count = 0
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
            count += record.units.count - kept.count
            placed[SpellingKeys.searchKey(record.spelling), default: []] += kept.map { given in
                var unit = given
                // The form changes neither the entry's spelling nor its order.
                unit.isBehind = true
                unit.isPlaced = true
                return unit
            }
        }
        forms = placed
        struckOutCount = count
        self.origins = origins
    }

    /// Whether a mark in a name parts it from the name without the mark: an apostrophe that parts
    /// two syllables or begins a last *s*, or a hyphen after its first letter (D-521).
    ///
    /// - Parameter name: The name.
    /// - Returns: True for *Xi'an*, *Alexi's*, and *A-line*; false for *T'ang*, *O'Campo*, and
    ///   *Abu-Bakr*, which are *Tang*, *Ocampo*, and *Abu Bakr*.
    private static func isSetApart(_ name: String) -> Bool {
        let letters = Array(SpellingKeys.withoutAccents(name).lowercased())
        return letters.indices.contains { place in
            let sign = letters[place]
            if sign == "-" {
                return place == 1
            }
            guard SpellingKeys.isApostrophe(sign), place > 1 else {
                return false
            }
            return PipelineConstants.vowelLetters.contains(letters[place - 1])
                || Array(letters[(place + 1)...]) == [possessiveLetter]
        }
    }

    /// A spelling's letters without the marks of stress, length, and tone.
    ///
    /// - Parameter spelling: The spelling.
    /// - Returns: The letters, in small letters.
    private static func unstressed(_ spelling: String) -> String {
        SpellingKeys.withoutStress(SpellingForm.letters(of: spelling))
    }

    /// A spelling's letters without the marks of pinyin's tones.
    ///
    /// - Parameter spelling: The spelling.
    /// - Returns: The letters, in small letters.
    private static func untoned(_ spelling: String) -> String {
        SpellingKeys.withoutTones(SpellingForm.letters(of: spelling))
    }

    /// Whether a native form is one of a name, which its spelling can part from the others of its
    /// search key (D-521).
    ///
    /// - Parameters:
    ///   - unit: The form, with the spelling that gave it: in another script, a romanization.
    ///   - name: The name.
    /// - Returns: False for another name.
    private static func isForm(_ unit: MergeUnit, of name: String) -> Bool {
        if isSetApart(name), SpellingKeys.mergeKey(unit.spelling) != SpellingKeys.mergeKey(name) {
            return false
        }
        let own = SpellingForm.accents(of: name)
        guard !own.isEmpty, own != SpellingForm.letters(of: unit.spelling) else {
            return true
        }
        // Pinyin's marks of tone are no letters of a name: *Zōngyí* is *Zongyi*.
        if unit.pronunciation.language.code == PipelineConstants.chineseLanguage {
            return untoned(unit.spelling) == untoned(name)
        }
        // Another script has no such letters, so only the romanization's own marks differ.
        let written = unit.pronunciation.written?.text ?? unit.spelling
        return !WritingScript.hasLatin(written)
            && !WritingScript.isWritten(written, in: eastAsianScripts)
            && unstressed(unit.spelling) == unstressed(name)
    }

    /// How many forms of a name's search key are not its own, its origin being another (D-475), or
    /// the name another (D-521).
    ///
    /// - Parameters:
    ///   - entryID: What makes it one entry.
    ///   - name: How it is spelled, with its own accents.
    /// - Returns: The two numbers.
    internal func refused(for entryID: EntryID, spelled name: String)
        -> (ofOtherOrigin: Int, ofOtherName: Int)
    {
        let every = forms[SpellingKeys.searchKey(entryID.mergeKey)]?.count ?? 0
        let allowed = units(for: entryID).count
        return (every - allowed, allowed - units(for: entryID, spelled: name).count)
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

    /// The native forms of a name's search key, as the review knows them.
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

    /// The native forms of a name, without those of another that a mark parts from it (D-521).
    ///
    /// - Parameters:
    ///   - entryID: What makes it one entry.
    ///   - name: How it is spelled, with its own accents.
    /// - Returns: The forms.
    internal func units(for entryID: EntryID, spelled name: String) -> [MergeUnit] {
        units(for: entryID).filter { Self.isForm($0, of: name) }
    }
}
