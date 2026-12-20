/// Reads the respellings of the VOA Pronunciation Guide into American English IPA (REQ-CONV-6,
/// `03` §3.6).
///
/// VOA's key is informal, so the table holds the spellings its own key page names and those the
/// saved pages showed it uses (D-173 to D-175). A syllable that does not parse rejects the row.
public enum VOAReader {
    /// The key.
    private static let key = RespellingKey(
        spellings: spellings,
        wholeSyllables: ["a": .fixed(["eɪ"])],
        shortVowels: [
            "a": .fixed(["æ"]), "e": .fixed(["ɛ"]), "i": .fixed(["ɪ"]), "o": .fixed(["ɑ"]),
            "u": uhSound,
        ],
        closingLetters: Set("bcdfgjklmnpqstvxz"),
        syllableEnds: ["o": .fixed(["oʊ"])],
        // D-197: y as a syllable's only vowel is aɪ, as in *DRY-foos*.
        syllabicY: .fixed(["aɪ"])
    )

    /// A hyphen that VOA sometimes writes with a space on each side, inside a word (D-366).
    private static let spacedHyphen = "-"

    /// "uh": ʌ in a stressed syllable and ə otherwise (`03` §3.6).
    private static let uhSound = KeySound.byStress(stressed: "ʌ", unstressed: "ə")

    /// er, err, ir, and ur: ɝ in a stressed syllable and ɚ otherwise (D-173).
    private static let rColored = KeySound.byStress(stressed: "ɝ", unstressed: "ɚ")

    /// The spellings, in small letters: `03` §3.6's, VOA's own key page's, and the rest D-173 to
    /// D-175 add.
    private static let spellings: [String: KeySound] = [
        "ah": .fixed(["ɑ"]), "eh": .fixed(["ɛ"]), "ih": .fixed(["ɪ"]), "uh": uhSound,
        "ay": .fixed(["eɪ"]), "ee": .fixed(["i"]), "eye": .fixed(["aɪ"]), "oh": .fixed(["oʊ"]),
        "yoo": .fixed(["j", "u"]), "aa": .fixed(["æ"]), "oo": .fixed(["u"]),
        "oy": .fixed(["ɔɪ"]), "ow": .fixed(["aʊ"]), "aw": .fixed(["ɔ"]), "ss": .fixed(["s"]),
        "zh": .fixed(["ʒ"]), "sh": .fixed(["ʃ"]), "ch": .fixed(["tʃ"]), "j": .fixed(["dʒ"]),
        "th": .fixed(["θ"]), "ng": .fixed(["ŋ"]), "g": .fixed(["ɡ"]), "r": .fixed(["ɹ"]),
        "y": .fixed(["j"]),
        // VOA's own key page (D-173).
        "eee": .fixed(["i"]), "aah": .fixed(["æ"]), "sss": .fixed(["s"]), "c": .fixed(["k"]),
        // D-173.
        "gh": .fixed(["ɡ"]), "kh": .fixed(["k"]), "ck": .fixed(["k"]), "air": .fixed(["ɛ", "ɹ"]),
        "er": rColored, "err": rColored, "ir": rColored, "ur": rColored,
        "or": .fixed(["ɔ", "ɹ"]), "ar": .fixed(["ɑ", "ɹ"]),
        // D-174: tch; D-175: hw.
        "tch": .fixed(["tʃ"]), "hw": .fixed(["w"]),
    ].merging(RespellingConsonants.plain) { table, _ in table }

    /// Reads a respelling, such as `fehr-HAHT ah-BAHSS`.
    ///
    /// - Parameter text: The respelling, with words separated by spaces.
    /// - Returns: The pronunciation, normalized (REQ-IPA-8).
    /// - Throws: `NotationError` naming the letter or syllable it cannot read, or `.invalid`.
    public static func read(_ text: String) throws(NotationError) -> AmericanIPA {
        try key.read(closingSpacedHyphens(text))
    }

    /// A respelling with each hyphen that stands between spaces read as a hyphen inside a word
    /// (`03` §3.6, D-366): "SHAHRL duh - GOHL" is "SHAHRL duh-GOHL".
    ///
    /// - Parameter text: The respelling.
    /// - Returns: The respelling, each " - " written "-".
    public static func closingSpacedHyphens(_ text: String) -> String {
        var pieces: [Substring] = []
        var joinsNext = false
        for piece in text.split(whereSeparator: \.isWhitespace) {
            if piece == spacedHyphen, !pieces.isEmpty {
                joinsNext = true
                continue
            }
            if joinsNext, let last = pieces.popLast() {
                pieces.append(last + spacedHyphen + piece)
            } else {
                pieces.append(piece)
            }
            joinsNext = false
        }
        if joinsNext, let last = pieces.popLast() {
            pieces.append(last + spacedHyphen)
        }
        return pieces.joined(separator: " ")
    }
}
