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

    /// The ʻokina of Hawaiian names, which English leaves out (REQ-UI-9, D-428).
    internal static let okina: Character = "ʻ"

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

    /// P-MRG-1: the contractions, which are no possessives (REQ-MRG-11, REQ-FLOW-10), with the
    /// apostrophe a merge key writes.
    internal static let contractions: Set<String> = [
        "he's", "here's", "how's", "it's", "let's", "she's", "that's", "there's", "this's",
        "what's", "when's", "where's", "who's", "why's",
    ]

    /// P-ENT-6: the longest original-language pronunciation, in characters as a reader sees them
    /// (D-83).
    internal static let longestOriginalIPA = 64

    /// P-ENT-10: the longest native spelling, counted as a reader sees it (REQ-ENT-10).
    internal static let longestNativeSpelling = 64

    /// P-ENT-1: the code of each kind.
    internal static let kindCodes: [EntryKind: String] = [
        .word: "word", .name: "name", .place: "place", .person: "person", .brand: "brand",
        .organization: "organization", .fiction: "fiction", .myth: "myth", .title: "title",
        .medicine: "medicine", .science: "science", .language: "language", .topic: "topic",
    ]

    /// P-ENT-1: the kinds in display order.
    internal static let kindOrder: [EntryKind] = [
        .word, .name, .place, .person, .brand, .organization, .fiction, .myth, .title, .medicine,
        .science, .language, .topic,
    ]

    /// `04` §2: the kinds whose records must give a context.
    internal static let kindsWithRecordContext: Set<EntryKind> = [
        .place, .person, .organization, .topic,
    ]

    /// P-ENT-2: the code of each label.
    internal static let labelCodes: [PronunciationLabel: String] = [
        .common: "common", .also: "also", .local: "local", .own: "self", .american: "american",
        .original: "original", .derived: "derived", .derivedMain: "derived main",
        .aiAnswer: "ai", .guess: "guess",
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

    /// P-SRC: the code of Wikipedia, whose references are articles' titles (REQ-DB-10), read by
    /// the app and the pipeline (REQ-ARCH-6, D-354).
    internal static let wikipediaSource = "wikipedia"

    /// P-SRC: the code of the AI answers made in bulk, whose entries step 3 and `gaps` may pass
    /// over (D-351, D-353).
    internal static let generatedSource = "generated"

    /// P-SRC: the code of the table of pinyin syllables, "Pinyin rules" (REQ-CONV-7, D-485).
    internal static let pinyinSource = "pinyin"

    /// REQ-WF-7: the confidence of a guess by the table of pinyin syllables, that of the source
    /// `pinyin` alone.
    internal static let pinyinConfidence = 0.9

    /// P-SRCH-7: the range of a key's popularity, from the lowest figure, which is also the
    /// figure with no data, to the figure of rank 1; read by the store and the pipeline
    /// (REQ-ARCH-6, D-354).
    internal static let popularityRange: ClosedRange<Int> = 1...255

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

    /// P-CONV-3: the names of the letters, the digits, and the ampersand of an initialism, by the
    /// small letter, each with its variants, the fullest first (REQ-IPA-11, D-459).
    internal static let letterNames: [Character: [[String]]] = [
        "a": [["eɪ"]], "b": [["b", "i"]], "c": [["s", "i"]], "d": [["d", "i"]], "e": [["i"]],
        "f": [["ɛ", "f"]], "g": [["dʒ", "i"]], "h": [["eɪ", "tʃ"]], "i": [["aɪ"]],
        "j": [["dʒ", "eɪ"]], "k": [["k", "eɪ"]], "l": [["ɛ", "l"]], "m": [["ɛ", "m"]],
        "n": [["ɛ", "n"]], "o": [["oʊ"]], "p": [["p", "i"]], "q": [["k", "j", "u"]],
        "r": [["ɑ", "ɹ"]], "s": [["ɛ", "s"]], "t": [["t", "i"]], "u": [["j", "u"]],
        "v": [["v", "i"]],
        "w": [
            ["d", "ʌ", "b", "ə", "l", "j", "u"], ["d", "ʌ", "b", "ə", "l", "j", "ə"],
            ["d", "ʌ", "b", "ə", "j", "u"], ["d", "ʌ", "b", "ə", "j", "ə"],
            ["d", "ʌ", "b", "l", "j", "u"], ["d", "ʌ", "b", "j", "u"], ["d", "ʌ", "b", "j", "ʊ"],
            ["d", "ʌ", "b", "j", "ə"],
        ],
        "x": [["ɛ", "k", "s"]], "y": [["w", "aɪ"]], "z": [["z", "i"]],
        "0": [["z", "ɪ", "ɹ", "oʊ"], ["oʊ"]], "1": [["w", "ʌ", "n"]], "2": [["t", "u"]],
        "3": [["θ", "ɹ", "i"]], "4": [["f", "ɔ", "ɹ"]], "5": [["f", "aɪ", "v"]],
        "6": [["s", "ɪ", "k", "s"]], "7": [["s", "ɛ", "v", "ə", "n"]], "8": [["eɪ", "t"]],
        "9": [["n", "aɪ", "n"]],
        "&": [["ə", "n", "d"], ["æ", "n", "d"], ["ə", "n"], ["æ", "n"]],
    ]

    /// REQ-IPA-11: the letter that ends the plural of an initialism, *TVs*, and is no name.
    internal static let pluralLetter: Character = "s"

    /// REQ-IPA-11: the sounds of that letter.
    internal static let pluralSounds: Set<[String]> = [["s"], ["z"]]

    /// P-PIN-1: the most syllables of a word the dictionary lacks that is read as pinyin (D-488).
    internal static let longestUnknownPinyin = 3

    /// P-PIN-2: the most syllables between two apostrophes, hyphens, or spaces of a name in
    /// pinyin.
    internal static let longestPinyin = 6

    /// P-SRCH-3: the shortest query, in letters and digits of its search key, that may take one
    /// edit (D-236).
    internal static let oneEditLength = 3

    /// P-SRCH-3: the shortest query, in letters and digits of its search key, that may take two
    /// edits (D-236).
    internal static let twoEditLength = 5

    /// P-SRCH-3: the most edits a query may take, for five or more letters and digits.
    internal static let mostEdits = 2

    /// P-SRCH-4: the cost of an edit, 1.0, in half-points so that costs stay whole numbers.
    internal static let editCost = 2

    /// P-SRCH-4: the cost of a cheap edit, 0.5, in half-points: a swap of neighboring letters, a
    /// substitution between neighboring keys, or a doubled or undoubled letter.
    internal static let cheapEditCost = 1

    /// P-SRCH-4: the cost of a letter typed two places from where it belongs, 1.0, in half-points
    /// (D-507).
    internal static let movedLetterCost = 2

    /// P-SRCH-4: what a changed first letter adds, once, 0.5, in half-points (D-236); a slip to a
    /// neighboring key adds nothing (D-506).
    internal static let firstLetterCost = 1

    /// P-SRCH-5: the highest cost of an automatic correction, 1.0, in half-points.
    internal static let automaticCorrectionCost = 2

    /// P-SRCH-5: the lowest popularity of an automatic correction (D-245).
    internal static let automaticCorrectionPopularity = 64

    /// P-SRCH-5: the lowest popularity of an automatic correction that costs more than a tiny
    /// slip, that of about the 3,000 most common words and names (D-490).
    internal static let commonCorrectionPopularity = 110

    /// P-SRCH-5: the highest cost of a tiny slip, 0.5, in half-points (D-490).
    internal static let tinySlipCost = 1

    /// P-SRCH-12: how much more popular the right word of a phrase must be than the word typed,
    /// 20, about three times as frequent (P-SRCH-7, D-489).
    internal static let phraseSlipMargin = 20

    /// P-SRCH-12: how many whole keys near a query, and how many that begin with it, are looked
    /// through for the phrase.
    internal static let phraseSlipMatches = 20

    /// P-SRCH-12: the fewest letters of the right word of a phrase with a slip.
    internal static let shortestSlippedWord = 3

    /// P-SRCH-12: the fewest letters typed of a phrase's last word that is cut short.
    internal static let shortestCutWord = 2

    /// P-SRCH-12: the popularity from which a word typed in a phrase is a common one, which is
    /// taken for no slip: *wine* in "dry wine" (D-510).
    internal static let commonPhraseWord = 80

    /// P-SRCH-13: how much more popular a word or name must be than the rare name typed to be
    /// offered above it, 42, ten times as frequent (P-SRCH-7, D-497).
    internal static let rareNameMargin = 42

    /// P-SRCH-13: how many whole keys near a rare name are looked through for them.
    internal static let rareNameMatches = 200

    /// P-SRCH-5: how much more popular a match at most 0.5 dearer must be to stop an automatic
    /// correction, 42, ten times as frequent (P-SRCH-7, D-307).
    internal static let automaticCorrectionRivalMargin = 42

    /// P-SRCH-5: how many whole keys near a query are looked through for its correction and for
    /// what is offered (REQ-SRCH-4, D-521).
    internal static let correctionMatches = 20

    /// P-SRCH-5: how much dearer a match that stops an automatic correction may be, 0.5, in
    /// half-points (D-307).
    internal static let automaticCorrectionRivalCost = 1

    /// P-SRCH-6: the most "Did you mean" words; step 4 reads one more match, so that P-SRCH-5
    /// sees a tie, in the app and in `gaps` alike (D-317, D-354).
    internal static let didYouMeanCount = 3

    /// P-WF-1: the fewest letters of a base word, counted in its search key.
    internal static let shortestBase = 3

    /// P-WF-2: the fewest letters of a part of a compound, counted in its search key.
    internal static let shortestCompoundPart = 3

    /// P-WF-3: how many of a base's pronunciations are carried over, unless more are main ones.
    internal static let carriedPronunciations = 2

    /// P-WF-8: the most pronunciations of a name, phrase, or compound, one for each way its words'
    /// main sounds go together.
    internal static let mostCombinedPronunciations = 4

    /// P-WF-4: the little words of a name, which take no stress in one (REQ-WF-8, D-491).
    internal static let littleWords: Set<String> = [
        "of", "the", "and", "a", "an", "de", "du", "da", "di", "del", "della", "des", "la", "le",
        "el", "al", "von", "van", "der", "den", "ibn", "bin", "bint",
    ]

    /// P-WF-4: the little words that are a name of their own where they open one: *Al Gore*, *Van
    /// Morrison*.
    internal static let namesWhenFirst: Set<String> = ["al", "van", "del", "des", "den", "der"]

    /// P-WF-5: how the rank of each numeral after a name is said, from "the First" (REQ-WF-9,
    /// D-491).
    internal static let ordinals: [(word: String, sound: String)] = [
        ("First", "ðə ˈfɝst"), ("Second", "ðə ˈsɛkənd"), ("Third", "ðə ˈθɝd"),
        ("Fourth", "ðə ˈfɔɹθ"), ("Fifth", "ðə ˈfɪfθ"), ("Sixth", "ðə ˈsɪksθ"),
        ("Seventh", "ðə ˈsɛvənθ"), ("Eighth", "ði ˈeɪtθ"), ("Ninth", "ðə ˈnaɪnθ"),
        ("Tenth", "ðə ˈtɛnθ"), ("Eleventh", "ði ɪˈlɛvənθ"), ("Twelfth", "ðə ˈtwɛlfθ"),
        ("Thirteenth", "ðə ˌθɝˈtinθ"), ("Fourteenth", "ðə ˌfɔɹˈtinθ"),
        ("Fifteenth", "ðə ˌfɪfˈtinθ"), ("Sixteenth", "ðə ˌsɪkˈstinθ"),
        ("Seventeenth", "ðə ˌsɛvənˈtinθ"), ("Eighteenth", "ði ˌeɪˈtinθ"),
        ("Nineteenth", "ðə ˌnaɪnˈtinθ"), ("Twentieth", "ðə ˈtwɛntiəθ"),
        ("Twenty-first", "ðə ˌtwɛntiˈfɝst"), ("Twenty-second", "ðə ˌtwɛntiˈsɛkənd"),
        ("Twenty-third", "ðə ˌtwɛntiˈθɝd"),
    ]

    /// P-WF-5: how the number of each numeral after any other word is said, from "one" (REQ-WF-9,
    /// D-511).
    internal static let cardinals: [(word: String, sound: String)] = [
        ("one", "ˈwʌn"), ("two", "ˈtu"), ("three", "ˈθɹi"), ("four", "ˈfɔɹ"), ("five", "ˈfaɪv"),
        ("six", "ˈsɪks"), ("seven", "ˈsɛvən"), ("eight", "ˈeɪt"), ("nine", "ˈnaɪn"),
        ("ten", "ˈtɛn"), ("eleven", "ɪˈlɛvən"), ("twelve", "ˈtwɛlv"), ("thirteen", "ˌθɝˈtin"),
        ("fourteen", "ˌfɔɹˈtin"), ("fifteen", "ˌfɪfˈtin"), ("sixteen", "ˌsɪkˈstin"),
        ("seventeen", "ˌsɛvənˈtin"), ("eighteen", "ˌeɪˈtin"), ("nineteen", "ˌnaɪnˈtin"),
        ("twenty", "ˈtwɛnti"), ("twenty-one", "ˌtwɛntiˈwʌn"), ("twenty-two", "ˌtwɛntiˈtu"),
        ("twenty-three", "ˌtwɛntiˈθɹi"),
    ]

    /// P-WF-5: names whose last letters are said as letters, by their search keys (D-491).
    internal static let namesWithLetters: Set<String> = ["jamiexx", "lilnasx", "malcolmx"]

    /// P-WF-6: the names of popes and kings that are everyday words first, by their search keys,
    /// after which a numeral is a rank all the same (REQ-WF-9, D-511).
    internal static let regnalNames: Set<String> = [
        "basil", "carol", "christian", "clement", "innocent", "paschal", "rama", "seti",
        "severus", "urban",
    ]

    /// P-WF-7: the words that are never a name beside a name, *my* in "my cousin vinny"
    /// (REQ-WF-5, D-517).
    internal static let functionWords: Set<String> = [
        "a", "about", "after", "all", "am", "an", "and", "any", "are", "as", "at", "be", "been",
        "before", "being", "but", "by", "can", "could", "did", "do", "does", "down", "each",
        "even", "for", "from", "had", "has", "have", "he", "her", "here", "him", "his", "how", "i",
        "if", "in", "into", "is", "it", "its", "just", "many", "may", "me", "more", "most", "much",
        "must", "my", "no", "nor", "not", "now", "of", "off", "on", "one", "or", "our", "out",
        "over", "own", "shall", "she", "should", "so", "some", "such", "than", "that", "the",
        "their", "them", "then", "there", "these", "they", "this", "those", "to", "too", "two",
        "under", "up", "us", "very", "was", "we", "were", "what", "when", "where", "which", "while",
        "who", "whom", "whose", "why", "with", "would", "you", "your",
    ]

    /// P-WF-7: the popularity from which a word is an everyday one beside a name too, when only the
    /// AI answers give the name that is spelled so: *make*, but not *gal* (REQ-WF-5, D-517).
    internal static let commonWordBesideName = 110

    /// P-CONF-4: a derived pronunciation's confidence, as a share of its base's.
    internal static let inflectionConfidence = 0.9

    /// P-CONF-5: a composed pronunciation's confidence, as a share of its lowest part's.
    internal static let compositionConfidence = 0.7

    /// REQ-WF-3, REQ-WF-6: how a built entry's detail starts, before what it was built from.
    internal static let builtDetailStart = "from "

    /// REQ-WF-6: what joins the parts in a composed entry's detail.
    internal static let builtDetailJoin = " + "

    /// REQ-WF-2: the sounds after which a plural or possessive adds ɪz.
    internal static let sibilants: Set<String> = ["s", "z", "ʃ", "ʒ", "tʃ", "dʒ"]

    /// REQ-WF-2: the sounds after which a plural or possessive adds s.
    internal static let voicelessBeforePlural: Set<String> = ["p", "t", "k", "f", "θ"]

    /// REQ-WF-2: the sounds after which a past adds ɪd.
    internal static let alveolarStops: Set<String> = ["t", "d"]

    /// REQ-WF-2: the sounds after which a past adds t.
    internal static let voicelessBeforePast: Set<String> = ["p", "k", "f", "θ", "s", "ʃ", "tʃ"]

    /// REQ-WF-1: the letters that are not consonants, for a doubled final consonant (D-244).
    internal static let vowelLetters: Set<Character> = ["a", "e", "i", "o", "u"]

    /// P-SRCH-9: the keys that touch each key on a QWERTY keyboard (D-236).
    ///
    /// Digits and other letters have none.
    internal static let keyboardNeighbors: [Character: String] = [
        "q": "wa", "w": "qeas", "e": "wrsd", "r": "etdf", "t": "ryfg", "y": "tugh", "u": "yihj",
        "i": "uojk", "o": "ipkl", "p": "ol", "a": "qwsz", "s": "weadzx", "d": "ersfxc",
        "f": "rtdgcv", "g": "tyfhvb", "h": "yugjbn", "j": "uihknm", "k": "iojlm", "l": "opk",
        "z": "asx", "x": "zcsd", "c": "xvdf", "v": "cbfg", "b": "vngh", "n": "bmhj", "m": "njk",
    ]

    /// The most records one answer from a model may have (REQ-ANS-1).
    internal static let mostAnswerRecords = 3

    /// P-EVAL-3: the most phonemes inserted, deleted, or substituted in an answer that is still
    /// close, after the comparison of REQ-MRG-2 (D-290).
    internal static let closeEdits = 1

    /// REQ-REV-14: the most phonemes inserted, deleted, or substituted in a pronunciation that is
    /// two off and not far.
    internal static let twoOffEdits = 2

    /// P-REV-6: the most parts of speech a sense has (REQ-ENT-1).
    internal static let longestSense = 3

    /// REQ-DB-1: what separates the tags of a stored sense.
    internal static let tagSeparator = ", "
}
