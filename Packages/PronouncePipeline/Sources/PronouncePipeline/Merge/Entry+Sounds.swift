import PronounceKit

/// An entry whose pronunciations are written otherwise, once the merge has made it (REQ-IPA-11,
/// D-492).
extension Entry {
    /// The entry with other pronunciations and everything else as it is.
    ///
    /// - Parameter pronunciations: The pronunciations, in display order.
    /// - Returns: The entry.
    /// - Throws: `EntryError` when it would break a rule of `04` §1.
    internal func with(pronunciations: [Pronunciation]) throws(EntryError) -> Entry {
        try Entry(
            spelling: spelling,
            kind: kind,
            pronunciations: pronunciations,
            context: context,
            detail: detail,
            isDetailFromAI: isDetailFromAI,
            sense: sense
        )
    }
}

/// A pronunciation written otherwise (REQ-IPA-11, D-492).
extension Pronunciation {
    /// The pronunciation with another text for the same sound, in the form of the one it has.
    ///
    /// - Parameter ipa: The American IPA.
    /// - Returns: The pronunciation.
    /// - Throws: `EntryError` when it would break a rule of `04` §1.
    internal func with(ipa: String) throws(EntryError) -> Self {
        try Self(
            ipa: ipa,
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
