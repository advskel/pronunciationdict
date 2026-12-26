/// Why a spelling is no name to ask (D-494).
internal enum NameFault: String, CaseIterable, Sendable {
    /// Letters that a wrong reading of the bytes made, as in *SobociÅski* and *DâHoore*, the mark
    /// of a lost letter, a character that cannot be seen, which no record may have, or the mark
    /// between the fields of an answer (REQ-GEN-12).
    case brokenText = "broken text"

    /// A capital letter in the middle, as in *SchrderMayra*.
    case capitalInside = "a capital letter inside"

    /// A letter three times in a row.
    case letterThrice = "a letter three times"

    /// More letters than a name has.
    case long = "too long"

    /// No vowel, as in *Bnrsl*.
    case noVowel = "no vowel"

    /// A character of another script.
    case script = "another script"

    /// Fewer letters than a name has.
    case short = "too short"

    /// The letters that can carry a syllable.
    private static let vowels: Set<Character> = ["a", "e", "i", "o", "u", "y"]

    /// What may stand before a capital letter inside a name: *McDonald*, *DeSouza*, *AbdulAziz*.
    private static let beginnings: Set<String> = [
        "Mc", "Mac", "De", "Di", "Da", "Du", "La", "Le", "Van", "Al", "El", "O", "D", "L", "Ben",
        "Bin", "Abu", "Ab", "Ibn", "Fitz", "St", "Del", "Della", "Dos", "Vander", "Von", "Lo",
        "Li", "Te", "Ni", "Nic", "Ó", "Ul", "Ud", "Ur", "Us", "Bint", "Ap", "Ker", "Abd",
        "Abdul", "Ait", "Aït", "Nor", "Mohd", "Ma", "Mb", "N", "M", "Ng", "Nyi", "Ka",
    ]

    /// The marks that part a name, after which a capital letter stands.
    private static let marks: Set<Character> = [
        "'", "\u{2019}", "\u{2018}", "\u{02BB}", "\u{02BC}", "\u{02BD}", "\u{02BE}", "\u{02BF}",
        "`", "\u{B4}",
    ]

    /// The mark that stands for a letter that was lost, and the one between an answer's fields.
    private static let strangeMarks: Set<Unicode.Scalar> = ["\u{FFFD}", "|"]

    /// The sorts of characters that cannot be seen.
    private static let unseen: Set<Unicode.GeneralCategory> = [
        .control, .format, .lineSeparator, .paragraphSeparator,
    ]

    /// The fault of a spelling.
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - key: Its search key.
    /// - Returns: The first fault found, or nil.
    internal static func fault(of spelling: String, key: String) -> Self? {
        if spelling.unicodeScalars.contains(where: { scalar in
            strangeMarks.contains(scalar) || unseen.contains(scalar.properties.generalCategory)
        }) {
            return .brokenText
        }
        if hasCapitalInside(spelling) {
            // English names join words with plain capitals; other capitals come from broken text.
            let letters = Array(spelling.dropFirst())
            let isBroken = letters.indices.contains { place in
                letters[place].isUppercase
                    && (!letters[place].isASCII || (place > 0 && letters[place - 1] == "\u{E2}"))
            }
            return isBroken ? .brokenText : .capitalInside
        }
        if spelling.contains(where: { !marks.contains($0) && !WritingScript.hasLatin(String($0)) })
        {
            return .script
        }
        if !key.contains(where: vowels.contains) {
            return .noVowel
        }
        let letters = Array(key.utf8)
        let pairs = zip(letters, letters.dropFirst()).map { $0 == $1 }
        if zip(pairs, pairs.dropFirst()).contains(where: { $0 && $1 }) {
            return .letterThrice
        }
        if letters.count > PipelineConstants.missingNameLetters.upperBound {
            return .long
        }
        return letters.count < PipelineConstants.missingNameLetters.lowerBound ? .short : nil
    }

    /// Whether a capital letter stands inside a word, but after one of the usual beginnings.
    ///
    /// - Parameter spelling: The spelling.
    /// - Returns: True when it does.
    private static func hasCapitalInside(_ spelling: String) -> Bool {
        spelling.split(whereSeparator: marks.contains).contains { word in
            guard let place = word.dropFirst().firstIndex(where: \.isUppercase) else {
                return false
            }
            return !beginnings.contains(String(word[..<place]))
                || word[place...].dropFirst().contains(where: \.isUppercase)
        }
    }
}
