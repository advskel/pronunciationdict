import PronounceKit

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
    private static let vowels: Set<Character> = ["a", "e", "i", "o", "u", "y", "\u{0259}"]

    /// The fewest letters of a word of a double name: a single letter is an initial.
    private static let fewestPartLetters = 2

    /// The first letters that a wrong reading of UTF-8 bytes as Windows-1252 makes of the lead byte
    /// of a letter: *Ã*, *Ä*, *Å*, and *Â* (R8-32).
    private static let misreadLeads: Set<Unicode.Scalar> = ["\u{C2}", "\u{C3}", "\u{C4}", "\u{C5}"]

    /// The characters that a wrong reading makes of the next byte: those of Latin-1 after the
    /// no-break space, and those that Windows-1252 has in the place of the controls, but for the
    /// quotation marks, which Irish names such as *Ó’Briain* have.
    private static let misreadFollows: Set<Unicode.Scalar> = Set(
        "¡¢£¤¥¦§¨©ª«¬®¯°±²³´µ¶·¸¹º»¼½¾¿€‚ƒ„…†‡ˆ‰Š‹ŒŽ•–—˜™š›œžŸ".unicodeScalars)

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
        "`", "\u{B4}", "\u{02B9}",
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
        // A hyphen begins a new word, which is tested as a word is (D-520).
        let words = spelling.split(
            omittingEmptySubsequences: false, whereSeparator: SpellingKeys.isHyphen
        )
        .map(String.init)
        if words.contains(where: beginsMisread) {
            return .brokenText
        }
        for word in words where hasCapitalInside(word) {
            // English names join words with plain capitals; other capitals come from broken text.
            let letters = Array(word.dropFirst())
            let isBroken = letters.indices.contains { place in
                letters[place].isUppercase
                    && (!letters[place].isASCII || (place > 0 && letters[place - 1] == "\u{E2}"))
            }
            return isBroken ? .brokenText : .capitalInside
        }
        let isOther = { (character: Character) in
            !marks.contains(character) && !SpellingKeys.isHyphen(character)
                && !WritingScript.hasLatin(String(character))
        }
        if spelling.contains(where: isOther) {
            return .script
        }
        let keys = words.map(SpellingKeys.searchKey)
        let isDouble = words.count > 1
        // A part of a double name that is a single letter is left out below, as too short.
        let hasNoVowel = { (key: String) in
            (!isDouble || key.count >= fewestPartLetters) && !key.contains(where: vowels.contains)
        }
        if keys.contains(where: hasNoVowel) {
            return .noVowel
        }
        if words.contains(where: hasLetterThrice) {
            return .letterThrice
        }
        let letters = key.utf8.count
        if letters > PipelineConstants.missingNameLetters.upperBound {
            return .long
        }
        let hasInitial = isDouble && keys.contains { key in key.count < fewestPartLetters }
        return letters < PipelineConstants.missingNameLetters.lowerBound || hasInitial
            ? .short : nil
    }

    /// Whether a word begins with letters that a wrong reading of the bytes of its first letter
    /// makes, as *Ãœnal* does for *Ünal*.
    ///
    /// - Parameter word: The word.
    /// - Returns: True when it does.
    private static func beginsMisread(_ word: String) -> Bool {
        var scalars = word.unicodeScalars.makeIterator()
        guard let lead = scalars.next(), let follow = scalars.next() else {
            return false
        }
        return misreadLeads.contains(lead) && misreadFollows.contains(follow)
    }

    /// Whether a word has a letter three times in a row, *ß* being itself and not *ss*.
    ///
    /// - Parameter word: The word.
    /// - Returns: True when it does.
    private static func hasLetterThrice(_ word: String) -> Bool {
        let pieces = word.split(separator: "\u{DF}", omittingEmptySubsequences: false)
        let letters = Array(
            pieces.map { piece in SpellingKeys.searchKey(String(piece)) }
                .joined(separator: "\u{DF}"))
        let pairs = zip(letters, letters.dropFirst()).map { $0 == $1 }
        return zip(pairs, pairs.dropFirst()).contains { $0 && $1 }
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
