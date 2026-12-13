/// Why a string cannot be put into the American English form (REQ-IPA-8, D-79).
public enum IPAError: Error, Sendable, Hashable {
    /// The string is empty or holds only spaces (D-79).
    case empty

    /// A stress mark has no vowel after it in its word (D-79).
    case markWithoutVowel

    /// A pronunciation of two or more syllables has no primary stress (D-78).
    case noPrimaryStress

    /// Two stress marks stand before one vowel (D-79).
    case twoMarksBeforeOneVowel

    /// A character or phoneme outside the symbol set (REQ-IPA-2).
    ///
    /// It is the symbol itself, so that the pipeline can count rejections by symbol.
    case unknownSymbol(String)

    /// A word has no vowel (REQ-IPA-6).
    case wordWithoutVowel
}
