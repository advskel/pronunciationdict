/// The American English IPA symbol set and the marks around it (`03` §2).
internal enum IPASymbols {
    /// The vowels of REQ-IPA-1.
    internal static let vowels: Set<String> = [
        "i", "ɪ", "eɪ", "ɛ", "æ", "ɑ", "ɔ", "oʊ", "ʊ", "u", "ʌ", "ə", "aɪ", "aʊ", "ɔɪ", "ɝ", "ɚ",
    ]

    /// The consonants of REQ-IPA-1, with `ɡ` as U+0261.
    internal static let consonants: Set<String> = [
        "p", "b", "t", "d", "k", "ɡ", "f", "v", "θ", "ð", "s", "z", "ʃ", "ʒ", "h", "tʃ", "dʒ", "m",
        "n", "ŋ", "l", "ɹ", "j", "w",
    ]

    /// The phonemes written with two letters, read greedily (REQ-IPA-3).
    ///
    /// A dot keeps apart the pairs that would otherwise read as one of these (REQ-IPA-4).
    internal static let twoLetterPhonemes: Set<String> = ["eɪ", "aɪ", "aʊ", "oʊ", "ɔɪ", "tʃ", "dʒ"]

    /// The symbol that table 2.1 rewrites but REQ-IPA-1 does not hold: `normalize` reads it and
    /// writes ɝ in its place.
    internal static let rewrittenVowel = "ɜ"

    /// The r-colored vowel ɝ, which table 2.1 writes for ɜ, ɜɹ, and ʌɹ, with or without stress.
    internal static let rColoredVowel = "ɝ"

    /// The r-colored schwa ɚ, which table 2.1 writes for əɹ, with or without stress.
    internal static let rColoredSchwa = "ɚ"

    /// The ɹ of REQ-IPA-1.
    internal static let rhotic = "ɹ"

    /// How many phonemes a vowel and the ɹ after it are, where a rule reads the two together
    /// (table 2.1, REQ-SYL-2).
    internal static let vowelAndRhotic = 2

    /// The vowel that the comparison of REQ-MRG-2 reads as ə where it is unstressed (D-27).
    internal static let reducibleVowel = "ɪ"

    /// The j of REQ-IPA-1, which D-415 leaves out after another consonant.
    internal static let palatalGlide = "j"

    /// The glide that joins a vowel ending so to the next one, as in ˈnuwɚk (D-428).
    internal static let linkingGlide: [Character: String] = [
        "i": "j", "ɪ": "j", "u": "w", "ʊ": "w",
    ]

    /// The stop said where a nasal is, which speakers add before a voiceless fricative, as in
    /// ˈmɛmpfəs (D-428).
    internal static let stopAfterNasal = ["m": "p", "n": "t", "ŋ": "k"]

    /// The fricatives said without the voice (D-428).
    internal static let voicelessFricatives: Set<String> = ["f", "θ", "s", "ʃ"]

    /// The vowel ɔ, which D-415 reads as ɑ where no ɹ follows it.
    internal static let openMidBackVowel = "ɔ"

    /// The vowel ɑ.
    internal static let openBackVowel = "ɑ"

    /// The schwa of REQ-IPA-1.
    internal static let schwa = "ə"

    /// The primary stress mark (REQ-IPA-1).
    internal static let primaryMark: Character = "ˈ"

    /// The secondary stress mark (REQ-IPA-1).
    internal static let secondaryMark: Character = "ˌ"

    /// The dot that keeps two phonemes apart (REQ-IPA-4).
    internal static let dot: Character = "."

    /// The tie bar, U+0361, that the speech form writes inside each two-letter phoneme
    /// (REQ-SPK-1).
    internal static let tieBar: Character = "\u{0361}"

    /// The space between words (REQ-IPA-2).
    internal static let space: Character = " "

    /// Whether a symbol is a vowel, ɜ included.
    ///
    /// - Parameter symbol: A phoneme.
    /// - Returns: True for a vowel of REQ-IPA-1 or ɜ.
    internal static func isVowel(_ symbol: String) -> Bool {
        vowels.contains(symbol) || symbol == rewrittenVowel
    }
}
