/// Tables 5.1 and 5.2 of `03`: the letters of a respelling.
internal enum RespellingTables {
    /// Vowels that depend on whether the syllable is open (table 5.1).
    internal static let openVowels: [String: String] = [
        "ɪ": "ih", "ɛ": "eh", "ʌ": "uh", "æ": "a", "ə": "uh", "ʊ": "uu",
    ]

    /// The same vowels in a closed syllable (table 5.1).
    internal static let closedVowels: [String: String] = [
        "ɪ": "i", "ɛ": "e", "ʌ": "u", "æ": "a", "ə": "uh", "ʊ": "uu",
    ]

    /// Vowels and r-colored nuclei written the same way in every syllable (table 5.1).
    internal static let fixedVowels: [String: String] = [
        "i": "ee", "eɪ": "ay", "ɑ": "ah", "ɔ": "aw", "oʊ": "oh", "u": "oo", "aʊ": "ow", "ɔɪ": "oy",
        "ɝ": "ur", "ɚ": "er", "ɑɹ": "ar", "ɔɹ": "or", "ɛɹ": "air", "ɪɹ": "eer", "ʊɹ": "oor",
    ]

    /// The diphthong written "eye" or "y" (REQ-RSP-4).
    internal static let eyeVowel = "aɪ"

    /// aɪ with no opening consonant, or after opening consonants ending in j (REQ-RSP-4).
    internal static let eyeAlone = "eye"

    /// aɪ after any other opening consonant (REQ-RSP-4).
    internal static let eyeAfterConsonant = "y"

    /// The consonant after which aɪ is still "eye" (REQ-RSP-4).
    internal static let yod = "j"

    /// Consonants not written as themselves (table 5.2).
    internal static let consonants: [String: String] = [
        "ɡ": "g", "θ": "th", "ð": "th", "ʃ": "sh", "ʒ": "zh", "tʃ": "ch", "dʒ": "j", "ŋ": "ng",
        "ɹ": "r", "j": "y",
    ]

    /// The consonant whose letters have a line under them, which tells the th of *this* from the
    /// th of *thin* (REQ-RSP-5, D-443).
    internal static let underlined = "ð"

    /// The s written "ss" when it alone closes a syllable (REQ-RSP-5).
    internal static let sibilant = "s"

    /// How a lone closing s is written (REQ-RSP-5).
    internal static let lonelySibilant = "ss"

    /// ŋ, written "n" before k or ɡ in its syllable (REQ-RSP-5).
    internal static let velarNasal = "ŋ"

    /// ŋ before k or ɡ (REQ-RSP-5).
    internal static let velarNasalBeforeStop = "n"

    /// The consonants after which ŋ is "n" (REQ-RSP-5).
    internal static let velarStops: Set<String> = ["k", "ɡ"]

    /// The vowels of a stressed syllable that REQ-SYL-4 closes.
    internal static let shortVowels: Set<String> = ["ɪ", "ɛ", "æ", "ʌ", "ʊ"]

    /// The consonants REQ-SYL-4 never takes (D-80).
    internal static let neverTaken: Set<String> = ["h", "j", "w", "ɹ"]

    /// The vowels that take a following ɹ as "rr" (D-81).
    internal static let vowelsBeforeDoubledR: Set<String> = ["æ", "ʌ"]

    /// The ɹ that D-81 moves, as written.
    internal static let doubledR = "rr"
}
