/// The sound of each syllable of pinyin, the standard spelling of Mandarin in Latin letters
/// (`03` §3.7, REQ-CONV-7, D-485, D-486).
///
/// A syllable is one or no opening consonant and a final. Its sound is that of the two, but after
/// j, q, and x, where a written u is the ü of *nü*, and for the i of *zhi* and *zi*, which is no
/// ee.
internal enum PinyinTable {
    /// The sound of each opening consonant.
    private static let openings: [String: [String]] = [
        "b": ["b"], "p": ["p"], "m": ["m"], "f": ["f"], "d": ["d"], "t": ["t"], "n": ["n"],
        "l": ["l"], "g": ["ɡ"], "k": ["k"], "h": ["h"], "j": ["dʒ"], "q": ["tʃ"], "x": ["ʃ"],
        "zh": ["dʒ"], "ch": ["tʃ"], "sh": ["ʃ"], "r": ["ɹ"], "z": ["d", "z"], "c": ["t", "s"],
        "s": ["s"],
    ]

    /// The sound of each final after a consonant.
    private static let finals: [String: [String]] = [
        "a": ["ɑ"], "o": ["oʊ"], "e": ["ʌ"], "ai": ["aɪ"], "ei": ["eɪ"], "ao": ["aʊ"],
        "ou": ["oʊ"], "an": ["ɑ", "n"], "en": ["ʌ", "n"], "ang": ["ɑ", "ŋ"], "eng": ["ʌ", "ŋ"],
        "ong": ["ʊ", "ŋ"], "i": ["i"], "ia": ["j", "ɑ"], "ie": ["j", "ɛ"], "iao": ["j", "aʊ"],
        "iu": ["j", "oʊ"], "ian": ["j", "ɛ", "n"], "in": ["ɪ", "n"], "iang": ["j", "ɑ", "ŋ"],
        "ing": ["ɪ", "ŋ"], "iong": ["j", "ʊ", "ŋ"], "u": ["u"], "ua": ["w", "ɑ"],
        "uo": ["w", "oʊ"], "uai": ["w", "aɪ"], "ui": ["w", "eɪ"], "uan": ["w", "ɑ", "n"],
        "un": ["ʊ", "n"], "uang": ["w", "ɑ", "ŋ"], "ue": ["w", "ɛ"],
        // The ü of a passport, where the letter is lacking.
        "v": ["u"], "ve": ["w", "ɛ"],
    ]

    /// The finals after j, q, and x that are written as others are and said otherwise.
    private static let finalsAfterPalatals: [String: [String]] = [
        "uan": ["w", "ɛ", "n"], "un": ["u", "n"],
    ]

    /// The consonants after which `finalsAfterPalatals` applies.
    private static let palatals: Set<String> = ["j", "q", "x"]

    /// The i after some consonants, by the consonant.
    private static let buzzedI: [String: [String]] = [
        "zh": ["ɝ"], "ch": ["ɝ"], "sh": ["ɝ"], "r": ["ɝ"], "z": ["ʌ"], "c": ["ʌ"], "s": ["ʌ"],
    ]

    /// The final whose sound `buzzedI` gives.
    private static let iFinal = "i"

    /// The finals each consonant has in Mandarin.
    private static let finalsOf: [String: String] = [
        "b": "a o ai ei ao an en ang eng i ie iao ian in ing u",
        "p": "a o ai ei ao ou an en ang eng i ie iao ian in ing u",
        "m": "a o e ai ei ao ou an en ang eng i ie iao iu ian in ing u",
        "f": "a o ei ou an en ang eng u",
        "d": "a e ai ei ao ou an en ang eng ong i ia ie iao iu ian ing u uo ui uan un",
        "t": "a e ai ao ou an ang eng ong i ie iao ian ing u uo ui uan un",
        "n": "a e ai ei ao ou an en ang eng ong i ie iao iu ian in iang ing u uo uan ue v ve",
        "l": "a o e ai ei ao ou an ang eng ong i ia ie iao iu ian in iang ing u uo uan un ue v ve",
        "g": "a e ai ei ao ou an en ang eng ong u ua uo uai ui uan un uang",
        "k": "a e ai ei ao ou an en ang eng ong u ua uo uai ui uan un uang",
        "h": "a e ai ei ao ou an en ang eng ong u ua uo uai ui uan un uang",
        "j": "i ia ie iao iu ian in iang ing iong u ue uan un",
        "q": "i ia ie iao iu ian in iang ing iong u ue uan un",
        "x": "i ia ie iao iu ian in iang ing iong u ue uan un",
        "zh": "a e ai ei ao ou an en ang eng ong i u ua uo uai ui uan un uang",
        "ch": "a e ai ao ou an en ang eng ong i u ua uo uai ui uan un uang",
        "sh": "a e ai ei ao ou an en ang eng i u ua uo uai ui uan un uang",
        "r": "e ao ou an en ang eng ong i u ua uo ui uan un",
        "z": "a e ai ei ao ou an en ang eng ong i u uo ui uan un",
        "c": "a e ai ao ou an en ang eng ong i u uo ui uan un",
        "s": "a e ai ao ou an en ang eng ong i u uo ui uan un",
    ]

    /// The syllables without a consonant of their own; *yue* and *yuan* are two in English.
    private static let alone: [String: [[String]]] = [
        "a": [["ɑ"]], "o": [["oʊ"]], "e": [["ʌ"]], "ai": [["aɪ"]], "ei": [["eɪ"]],
        "ao": [["aʊ"]], "ou": [["oʊ"]], "an": [["ɑ", "n"]], "en": [["ʌ", "n"]],
        "ang": [["ɑ", "ŋ"]], "er": [["ɑ", "ɹ"]], "yi": [["j", "i"]], "ya": [["j", "ɑ"]],
        "ye": [["j", "ɛ"]], "yao": [["j", "aʊ"]], "you": [["j", "oʊ"]],
        "yan": [["j", "ɛ", "n"]], "yin": [["j", "ɪ", "n"]], "yang": [["j", "ɑ", "ŋ"]],
        "ying": [["j", "ɪ", "ŋ"]], "yong": [["j", "ʊ", "ŋ"]], "wu": [["w", "u"]],
        "wa": [["w", "ɑ"]], "wo": [["w", "oʊ"]], "wai": [["w", "aɪ"]], "wei": [["w", "eɪ"]],
        "wan": [["w", "ɑ", "n"]], "wen": [["w", "ʌ", "n"]], "wang": [["w", "ɑ", "ŋ"]],
        "weng": [["w", "ʌ", "ŋ"]], "yu": [["j", "u"]], "yun": [["j", "u", "n"]],
        "yue": [["j", "u"], ["ɛ"]], "yuan": [["j", "u"], ["ɛ", "n"]],
    ]

    /// The English syllables of each pinyin syllable, by its letters in small.
    internal static let sounds: [String: [[String]]] = {
        var all = alone
        for (opening, consonants) in openings {
            for part in finalsOf[opening, default: ""].split(separator: " ") {
                let final = String(part)
                let own =
                    (final == iFinal ? buzzedI[opening] : nil)
                    ?? (palatals.contains(opening) ? finalsAfterPalatals[final] : nil)
                    ?? finals[final] ?? []
                all[opening + final] = [consonants + own]
            }
        }
        return all
    }()

    /// The letters of the longest syllable, *zhuang*.
    internal static let longestSyllable = sounds.keys.map(\.count).max() ?? 0
}
