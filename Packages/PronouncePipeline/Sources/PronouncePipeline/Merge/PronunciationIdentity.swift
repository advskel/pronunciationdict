import PronounceKit

/// What pronunciations of one entry must share to be joined into one (REQ-MRG-2, REQ-MRG-7).
internal enum PronunciationIdentity: Sendable, Hashable {
    /// An American pronunciation, by its same-sound key (REQ-MRG-2, D-112).
    case american(SameSoundKey)

    /// An original-language pronunciation, by its language and exact text (REQ-MRG-7, R1-47).
    case original(LanguageTag, ExactText)

    /// Finds the identity of a record's pronunciation.
    ///
    /// An American pronunciation is normalized in its form, and its identity is made from the
    /// normalized phonemes. A record's pronunciation is already in its stored form
    /// (REQ-REC-1), so normalizing changes nothing; one that is not, in an unchecked value, gets
    /// the identity of its normalized form here and is refused when the entry is made (R1-54).
    ///
    /// - Parameters:
    ///   - pronunciation: The pronunciation.
    ///   - source: Its source, since the override list keeps the vowel before ɹ (REQ-IPA-10).
    /// - Returns: The identity.
    /// - Throws: `IPAError` when an American pronunciation cannot be normalized in its form.
    internal static func of(
        _ pronunciation: RecordPronunciation, source: SourceCode
    ) throws(IPAError) -> Self {
        guard pronunciation.language.isAmericanEnglish else {
            return .original(pronunciation.language, ExactText(pronunciation.ipa))
        }
        let keepsVowels =
            source == .override || pronunciation.label?.keepsVowelsBeforeR == true
        let form: IPAForm = keepsVowels ? .keepingVowelsBeforeR : .generalAmerican
        return .american(SameSoundKey(try AmericanIPA(pronunciation.ipa, form: form)))
    }
}
