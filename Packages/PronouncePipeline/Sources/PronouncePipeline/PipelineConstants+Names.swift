/// The values of REQ-IMP-4 and of the Wikipedia importer that R2 added (D-194, D-195, D-202,
/// D-203, D-220, D-221, R2-35).
extension PipelineConstants {
    /// `05` table 3.3 (REQ-IMP-4, D-202): the letters that can end each last sound, matched on
    /// the end of a candidate's search key.
    internal static let lastLetters: [String: [String]] = [
        "p": ["p"], "b": ["b"], "t": ["t", "d", "th", "tr"], "d": ["d"],
        "k": ["k", "c", "ch", "q", "qu", "g", "kh", "gh"], "ɡ": ["g", "gu", "gh"],
        "f": ["f", "ph", "gh", "v"], "v": ["v", "f", "w", "vr"], "θ": ["th"], "ð": ["th", "dd"],
        "s": ["s", "c", "x", "z"], "z": ["s", "z", "x"], "ʃ": ["sh", "ch", "s", "x", "z", "sc"],
        "ʒ": ["g", "j", "s", "zh"], "h": ["h"], "tʃ": ["ch", "c", "cz", "cs"],
        "dʒ": ["g", "j", "dj"], "m": ["m", "mb", "mn"], "n": ["n"], "ŋ": ["ng", "n", "ngh"],
        "l": ["l"], "ɹ": ["r"], "j": ["y", "j"], "w": ["w"],
        "i": ["e", "i", "y", "ea"], "ɪ": ["e", "i", "y"], "eɪ": ["a", "e", "i", "y", "er", "eil"],
        "ɛ": ["e", "a"], "æ": ["a"], "ɑ": ["a", "o", "oi", "aw"], "ɔ": ["a", "o", "aw", "au"],
        "oʊ": ["o", "ow", "oe", "au", "ou", "ough"], "ʊ": ["u", "o"],
        "u": ["u", "o", "ew", "ue", "uw", "ough"], "ʌ": ["u", "a", "o"], "ə": ["a", "e", "u", "r"],
        "ɚ": ["r"], "ɝ": ["r"], "aɪ": ["i", "y", "igh", "ae", "aj"],
        "aʊ": ["ow", "au", "ao", "ou", "ough"], "ɔɪ": ["oy", "oi"],
    ]

    /// `05` table 3.3: the final e, which is skipped when the letters before it end the sound.
    internal static let silentFinalE = "e"

    /// `05` table 3.3: the final letters that may be silent after any sound's letters.
    internal static let silentAfterAnySound = ["s", "t"]

    /// `05` table 3.3: the final letters that may be silent after a vowel's letters (French
    /// *Dumas*, *Bordeaux*, *Renault*, *Proulx*; *Nineveh*, *Leigh*).
    internal static let silentAfterVowel = ["s", "t", "d", "x", "z", "h", "gh", "lt", "lx"]

    /// `05` §3, D-411, D-420: how the title of a Wikipedia page begins that lists or tells things
    /// about its subject.
    internal static let listTitleBeginnings = [
        "List of ", "Lists of ", "Outline of ", "Names of ", "History of ", "Bibliography of ",
    ]

    /// `05` §3, D-420: how the title of a Wikipedia page begins that names a person by what was
    /// done to them.
    internal static let fateTitleBeginnings = [
        "Murder of ", "Murders of ", "Killing of ", "Killings of ", "Death of ", "Shooting of ",
        "Assassination of ", "Disappearance of ", "Suicide of ",
    ]

    /// P-NAME-1 (D-194): the particles, which never stand alone as a candidate of REQ-IMP-4.
    internal static let particles: Set<String> = [
        "de", "del", "della", "der", "des", "di", "du", "la", "le", "les", "van", "von", "of",
        "the",
    ]

    /// P-MRG-3: how many of the most frequent words say that a name is written without an accent
    /// (REQ-MRG-8, D-455).
    internal static let commonSpellingsConsidered = 50_000

    /// P-MRG-4: how much rarer than the plain spelling the accented one of a word or a name may be
    /// in English text, in centibels: at least a quarter as frequent, about one text in five
    /// (REQ-MRG-8, D-508, D-512).
    internal static let accentMargin = 60

    /// The letter that no romanization has, so that a name with it is another than its plain
    /// spelling in any other script (REQ-MRG-8, D-521).
    internal static let letterOfLatinAlone: Character = "ñ"

    /// P-MRG-4: how much rarer the accented spelling of a name may be where another language writes
    /// the plain one, in centibels: at least half as frequent (REQ-MRG-8, D-512).
    internal static let sharedNameMargin = 30

    /// P-MRG-4: the words that stay plain though a rule would give them an accent: the word
    /// frequency list misspells the French *électricité*, *estadio* is Spanish, and only Portuguese
    /// writes it with one, and the Mexican *ese* is seldom written *ése* (D-508).
    internal static let plainWords: Set<String> = ["electricite", "ese", "estadio"]

    /// P-MRG-4: the last names of the 2020 Census, by rank, that are written plain though a source
    /// gives them an accent and their letters are an everyday word: *Begum*, not *Begüm* (D-512).
    internal static let plainSurnameRank = 5_000

    /// The names whose English entry in Wiktionary speaks of a language only in passing, by search
    /// key, with the languages (REQ-MRG-13, D-516).
    ///
    /// *Jason* has "a Greek rendering of Joshua", *Amber* is from the Arabic word for ambergris,
    /// and *Arnold* is compared with other languages' names. What those languages write is the
    /// English name in their letters: Τζέισον.
    internal static let passingOrigins: [String: Set<String>] = [
        "amber": ["ar"], "arnold": ["ru"], "jason": ["el"],
    ]

    /// The languages whose names English text writes without their accents (REQ-MRG-8, D-512).
    internal static let plainInEnglish: Set<String> = ["ja", "vi", "zh"]

    /// `05` §3 (R2-35): templates whose names do not start or end with "infobox" but which are
    /// infoboxes.
    internal static let boxInfoboxes: Set<String> = [
        "taxobox", "automatic taxobox", "speciesbox", "subspeciesbox", "infraspeciesbox",
        "hybridbox", "virusbox", "chembox", "drugbox", "reactionbox",
    ]

    /// `05` table 3.2 (D-221): the infoboxes that give no kind, so that the title decides.
    internal static let infoboxesWithoutKind: Set<String> = ["given name2", "family name"]

    /// `05` table 3.2, D-423: what a short description says of a figure of scripture or myth,
    /// in small letters.
    internal static let scripturePhrases = [
        "biblical", "the bible", "hebrew bible", "new testament", "book of ",
        "acts of the apostles",
        "abrahamic", "archangel", "hebrew prophet", "israelite prophet", "jaredite prophet",
        "mytholog", "mythical", "legendary", "deity",
    ]

    /// `05` table 3.2, D-423: the word that tells a scholar of scripture from a figure in it.
    internal static let scholarWord = "scholar"

    /// D-220: the words of a short description that make a musical artist without a
    /// `background` field a group.
    internal static let groupWords: Set<String> = [
        "band", "group", "duo", "trio", "orchestra", "choir",
    ]

    /// D-203: the names of an infobox's pronunciation field, the one field whose templates are
    /// read; infoboxes name it in these three ways, and a second one takes a number
    /// (`pronounce2`).
    internal static let pronunciationFields: Set<String> = [
        "pronunciation", "pronounced", "pronounce",
    ]
}
