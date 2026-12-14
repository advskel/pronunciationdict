import PronounceKit

/// What pronunciations of one entry must share to be joined into one (REQ-MRG-2, REQ-MRG-7).
internal enum PronunciationIdentity: Sendable, Hashable {
    /// An American pronunciation, by its same-sound key (REQ-MRG-2, D-112).
    case american(SameSoundKey)

    /// An original-language pronunciation, by its language and exact text (REQ-MRG-7).
    case original(LanguageTag, String)

    /// Finds the identity of a record's pronunciation.
    ///
    /// - Parameters:
    ///   - pronunciation: The pronunciation.
    ///   - source: Its source, since the override list keeps the vowel before ɹ (REQ-IPA-10).
    /// - Returns: The identity.
    /// - Throws: `IPAError` when an American pronunciation is not valid in its form.
    internal static func of(
        _ pronunciation: RecordPronunciation, source: SourceCode
    ) throws(IPAError) -> Self {
        guard pronunciation.language.isAmericanEnglish else {
            return .original(pronunciation.language, pronunciation.ipa)
        }
        let keepsVowels =
            source == .override || pronunciation.label?.keepsVowelsBeforeR == true
        let form: IPAForm = keepsVowels ? .keepingVowelsBeforeR : .generalAmerican
        return .american(SameSoundKey(try AmericanIPA(pronunciation.ipa, form: form)))
    }
}
