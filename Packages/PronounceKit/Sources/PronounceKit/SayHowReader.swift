/// Reads the respellings of the Library of Congress's guide to names of public figures into
/// American English IPA (REQ-CONV-6, `03` §3.6).
///
/// The guide is Say How?. Its key is the page's own (Ā as in *able*), with the rows that the
/// saved page showed it needs
/// (D-174, D-175). A bracketed sound such as [N] holds a letter the table lacks, so it rejects the
/// respelling.
public enum SayHowReader {
    /// The key: the table of `03` §3.6 with the readings both keys share (D-174, D-175).
    private static let key = RespellingKey(
        spellings: spellings,
        wholeSyllables: [:],
        shortVowels: [:],
        closingLetters: [],
        syllableEnds: [:],
        syllabicY: nil
    )

    /// The spellings of `03` §3.6, in small letters.
    private static let spellings: [String: KeySound] = [
        "ā": .fixed(["eɪ"]), "ä": .fixed(["ɑ"]), "a": .fixed(["æ"]), "â": .fixed(["ɛ"]),
        "ē": .fixed(["i"]), "e": .fixed(["ɛ"]), "ī": .fixed(["aɪ"]), "i": .fixed(["ɪ"]),
        "ō": .fixed(["oʊ"]), "o": .fixed(["ɑ"]), "ô": .fixed(["ɔ"]), "oo": .fixed(["u"]),
        "ü": .fixed(["ʊ"]), "u": .fixed(["ʌ"]), "ûr": .fixed(["ɝ"]), "yoo": .fixed(["j", "u"]),
        "ə": .fixed(["ə"]), "ər": .fixed(["ɚ"]), "ch": .fixed(["tʃ"]), "j": .fixed(["dʒ"]),
        "kh": .fixed(["k"]), "oi": .fixed(["ɔɪ"]), "ou": .fixed(["aʊ"]), "sh": .fixed(["ʃ"]),
        "zh": .fixed(["ʒ"]), "th": .fixed(["θ"]), "ng": .fixed(["ŋ"]), "g": .fixed(["ɡ"]),
        "y": .fixed(["j"]), "r": .fixed(["ɹ"]),
        // D-174: x and c, the look-alike schwas, and tch; D-175: hw.
        "x": .fixed(["k", "s"]), "c": .fixed(["k"]), "\u{01DD}": .fixed(["ə"]),
        "\u{04D9}": .fixed(["ə"]), "tch": .fixed(["tʃ"]), "hw": .fixed(["w"]),
    ].merging(RespellingConsonants.plain) { table, _ in table }

    /// Reads a respelling, such as `PĒ-bod-ē`.
    ///
    /// - Parameter text: The respelling, without its parentheses.
    /// - Returns: The pronunciation, normalized (REQ-IPA-8).
    /// - Throws: `NotationError` naming the letter or syllable it cannot read, or `.invalid`.
    public static func read(_ text: String) throws(NotationError) -> AmericanIPA {
        try key.read(text)
    }
}
