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

    /// P-KEY-5's hyphens and dashes, which split a name's word into parts for REQ-IMP-4 (D-195)
    /// and count as word breaks when a respelling is lined up with its name (D-196).
    internal static let nameHyphens: Set<Character> = [
        "-", "\u{2010}", "\u{2011}", "\u{2012}", "\u{2013}", "\u{2014}", "\u{2015}", "\u{2212}",
    ]

    /// P-NAME-1 (D-194): the particles, which never stand alone as a candidate of REQ-IMP-4.
    internal static let particles: Set<String> = [
        "de", "del", "della", "der", "des", "di", "du", "la", "le", "les", "van", "von", "of",
        "the",
    ]

    /// `05` §3 (R2-35): templates whose names do not start or end with "infobox" but which are
    /// infoboxes.
    internal static let boxInfoboxes: Set<String> = [
        "taxobox", "automatic taxobox", "speciesbox", "subspeciesbox", "infraspeciesbox",
        "hybridbox", "virusbox", "chembox", "drugbox", "reactionbox",
    ]

    /// `05` table 3.2 (D-221): the infoboxes that give no kind, so that the title decides.
    internal static let infoboxesWithoutKind: Set<String> = ["given name2", "family name"]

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
