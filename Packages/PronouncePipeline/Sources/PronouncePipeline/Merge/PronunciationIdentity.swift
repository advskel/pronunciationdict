import PronounceKit

/// What a record's pronunciation is, for telling whether it is the same as another (REQ-MRG-2,
/// REQ-MRG-7).
///
/// Two identities are the same sound by `isSameSound(as:)`. That test is not transitive
/// (D-215), so the pronunciations of one entry are joined by `SoundGroups`, which links them
/// through each other.
internal enum PronunciationIdentity: Sendable, Hashable {
    /// An American pronunciation, by its form normalized in its form of IPA (REQ-MRG-2, D-112).
    case american(AmericanIPA)

    /// An original-language pronunciation, by its language and exact text (REQ-MRG-7, R1-47).
    case original(LanguageTag, ExactText)

    /// The American form, or nil for an original-language pronunciation.
    internal var americanForm: AmericanIPA? {
        guard case .american(let form) = self else {
            return nil
        }
        return form
    }

    /// Finds the identity of a record's pronunciation.
    ///
    /// An American pronunciation is normalized in its form, and its identity is the normalized
    /// form. A record's pronunciation is already in its stored form (REQ-REC-1), so normalizing
    /// changes nothing; one that is not, in an unchecked value, gets the identity of its
    /// normalized form here and is refused when the entry is made (R1-54).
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
        return .american(try AmericanIPA(pronunciation.ipa, form: form))
    }

    /// Whether any of one set of pronunciations is the same sound as any of another.
    ///
    /// This is also whether the two sets share a group when they are joined by `SoundGroups`
    /// together: a chain of linked forms that starts in one set and ends in the other has a link
    /// from one set to the other.
    ///
    /// - Parameters:
    ///   - first: Some pronunciations.
    ///   - second: Others.
    /// - Returns: True when one of `first` is the same sound as one of `second`.
    internal static func shareSound(
        _ first: some Sequence<Self>, _ second: some Sequence<Self>
    ) -> Bool {
        first.contains { one in second.contains { one.isSameSound(as: $0) } }
    }

    /// Whether this pronunciation counts as the same as another, taken alone: for American
    /// ones, REQ-MRG-2's test with D-215's word spaces and primary stresses; for originals, the
    /// same language and exact text (REQ-MRG-7).
    ///
    /// - Parameter other: Another pronunciation.
    /// - Returns: True when the two count as the same.
    internal func isSameSound(as other: Self) -> Bool {
        guard self != other else {
            return true
        }
        guard let mine = americanForm, let theirs = other.americanForm else {
            return false
        }
        return mine.isSameSound(as: theirs)
    }
}
