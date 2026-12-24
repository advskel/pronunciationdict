import PronounceKit

/// An entry whose initialisms are written letter by letter (REQ-IPA-11, D-459).
extension Entry {
    /// The entry with a space between the names of the letters, in each American pronunciation that
    /// says its spelling, or a word of it, by them: *DNA* ˌdi ˌɛn ˈeɪ.
    ///
    /// - Returns: The entry.
    /// - Throws: `EntryError` when two of its pronunciations become one, which the merge has joined
    ///   already (REQ-MRG-2).
    internal func withLettersApart() throws(EntryError) -> Entry {
        var said: [Pronunciation] = []
        for pronunciation in pronunciations {
            said.append(try pronunciation.withLettersApart(in: spelling))
        }
        guard said != pronunciations else {
            return self
        }
        return try Entry(
            spelling: spelling,
            kind: kind,
            pronunciations: said,
            context: context,
            detail: detail,
            isDetailFromAI: isDetailFromAI,
            sense: sense
        )
    }
}

/// A pronunciation of an initialism, written letter by letter (REQ-IPA-11, D-459).
extension Pronunciation {
    /// The pronunciation with the letters of an initialism apart; one in another language stays as
    /// it is.
    ///
    /// - Parameter spelling: The spelling it says.
    /// - Returns: The pronunciation.
    /// - Throws: `EntryError` when it would break a rule of `04` §1.
    internal func withLettersApart(in spelling: String) throws(EntryError) -> Self {
        let form: IPAForm = keepsVowelsBeforeR ? .keepingVowelsBeforeR : .generalAmerican
        guard let own = americanIPA?.withLettersApart(in: spelling, form: form), own.text != ipa
        else {
            return self
        }
        return try Self(
            ipa: own.text,
            language: language,
            label: label,
            sources: sources,
            confidence: confidence,
            note: note,
            reviewed: reviewed,
            references: references,
            builtFromKeptVowels: keepsVowelsBeforeR
        )
    }
}
