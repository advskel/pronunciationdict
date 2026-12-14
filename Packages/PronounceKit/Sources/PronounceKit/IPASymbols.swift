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

    /// The r-colored vowel that every form of ɜ becomes (table 2.1).
    internal static let stressedRColored = "ɝ"

    /// The unstressed r-colored vowel (table 2.1).
    internal static let unstressedRColored = "ɚ"

    /// The ɹ of REQ-IPA-1.
    internal static let rhotic = "ɹ"

    /// The vowel that the comparison of REQ-MRG-2 reads as ə where it is unstressed (D-27).
    internal static let reducibleVowel = "ɪ"

    /// The schwa of REQ-IPA-1.
    internal static let schwa = "ə"

    /// The primary stress mark (REQ-IPA-1).
    internal static let primaryMark: Character = "ˈ"

    /// The secondary stress mark (REQ-IPA-1).
    internal static let secondaryMark: Character = "ˌ"

    /// The dot that keeps two phonemes apart (REQ-IPA-4).
    internal static let dot: Character = "."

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
