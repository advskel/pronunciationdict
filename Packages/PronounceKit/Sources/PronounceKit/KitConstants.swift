/// The values of `docs/spec/00-parameters.md` that PronounceKit uses, each cited by its ID
/// (REQ-ARCH-6).
internal enum KitConstants {
    /// P-KEY-1: the letters replaced before marks are stripped.
    ///
    /// Each is matched in either case (D-72); the keys are small letters.
    internal static let foldedLetters: [Character: String] = [
        "ß": "ss", "æ": "ae", "œ": "oe", "ø": "o", "đ": "d", "ð": "d", "þ": "th", "ł": "l",
        "ı": "i",
    ]

    /// P-KEY-2: the apostrophes, deleted from a search key and written `'` in a merge key, the
    /// ʻokina among them (D-164), and ʾ, ʿ, and ʽ (D-213).
    internal static let apostrophes: Set<Character> = [
        "'", "’", "‘", "ʼ", "`", "´", "ʻ", "\u{02BE}", "\u{02BF}", "\u{02BD}",
    ]

    /// P-KEY-2: the period, deleted from a search key.
    internal static let period: Character = "."

    /// P-KEY-3: the letters of the alternate spelling key.
    ///
    /// Each is matched in either case (D-72); the keys are small letters.
    internal static let alternateLetters: [Character: String] = ["ä": "ae", "ö": "oe", "ü": "ue"]

    /// P-KEY-5: the hyphens of a merge key and of a query's tokens (D-73).
    ///
    /// They are the hyphen-minus, the Unicode hyphens and dashes, and the minus sign. Every
    /// Unicode space counts as a space.
    internal static let hyphens: Set<Character> = [
        "-", "\u{2010}", "\u{2011}", "\u{2012}", "\u{2013}", "\u{2014}", "\u{2015}", "\u{2212}",
    ]

    /// P-ENT-6: the longest original-language pronunciation, in characters as a reader sees them
    /// (D-83).
    internal static let longestOriginalIPA = 64

    /// P-ENT-1: the code of each kind, in display order.
    internal static let kindCodes: [EntryKind: String] = [
        .word: "word", .name: "name", .place: "place", .person: "person",
        .organization: "organization", .topic: "topic",
    ]

    /// P-ENT-1: the kinds in display order.
    internal static let kindOrder: [EntryKind] = [
        .word, .name, .place, .person, .organization, .topic,
    ]

    /// P-ENT-2: the code of each label.
    internal static let labelCodes: [PronunciationLabel: String] = [
        .common: "common", .also: "also", .local: "local", .own: "self", .american: "american",
        .original: "original", .derived: "derived", .aiAnswer: "ai", .guess: "guess",
    ]

    /// P-ENT-3: the code of each tag that carries no text, with the five parts of speech of
    /// D-98.
    internal static let tagCodes: [PronunciationTag: String] = [
        .noun: "noun", .verb: "verb", .adjective: "adjective", .adverb: "adverb", .past: "past",
        .pastParticiple: "past participle", .present: "present", .determiner: "determiner",
        .pronoun: "pronoun", .preposition: "preposition", .interjection: "interjection",
        .conjunction: "conjunction", .numeral: "numeral", .stressed: "stressed",
    ]

    /// P-ENT-3: the tags that carry no text, in the order the parameter lists them, which is the
    /// order a note is written in (REQ-MRG-6, D-110).
    internal static let tagOrder: [PronunciationTag] = [
        .noun, .verb, .adjective, .adverb, .past, .pastParticiple, .present, .determiner,
        .pronoun, .preposition, .interjection, .conjunction, .numeral, .stressed,
    ]

    /// P-ENT-3: the prefix of a usage tag, which the usage text follows.
    internal static let usageTagPrefix = "usage:"

    /// P-ENT-4: the language code of American English.
    internal static let americanEnglish = "en-US"

    /// P-SRC: the code of the override list, whose pronunciations keep the vowel before ɹ
    /// (REQ-IPA-10).
    internal static let overrideSource = "override"

    /// P-CONV-1: the most readings one General IPA string gives through its optional parts
    /// (D-85).
    internal static let mostReadings = 4

    /// P-CONV-2: the vowel pairs that mark a transcription of another accent wherever they stand,
    /// əʊ (D-141) and the pairs of D-198. ɛə is also a centering pair: before an r that no vowel
    /// follows it is read as ɛɹ (D-216).
    internal static let foreignVowelPairs: Set<String> = [
        "əʊ", "ɛə", "ʌɪ", "ɔʊ", "ɛɪ", "ɑɪ", "ɑʊ", "ʌʊ",
    ]

    /// P-CONV-2: the centering vowel pairs, which mark another accent before an r that a vowel
    /// follows (D-198), and are read as ɪɹ, ʊɹ, ɛɹ before an r that none follows (D-216).
    internal static let centeringVowelPairs: Set<String> = ["ɪə", "ʊə", "ɛə"]
}
