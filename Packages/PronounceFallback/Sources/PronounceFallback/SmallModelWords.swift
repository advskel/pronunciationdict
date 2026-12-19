import PronounceKit

/// The words of a query as the small model is given them (REQ-FB-2, D-260, D-279).
internal enum SmallModelWords {
    /// The letters the small model is given, besides the apostrophe.
    private static let letters = Set("abcdefghijklmnopqrstuvwxyz")

    /// The apostrophe the small model reads.
    private static let apostrophe: Character = "'"

    /// A letter put on each side of a character to ask `SpellingKeys` whether it parts words.
    private static let probeLetter = "a"

    /// How many tokens the probe letters make when the character between them parts words.
    private static let partedTokens = 2

    /// The words: split as a query's tokens are (REQ-KEY-5), lowercased, every apostrophe of
    /// P-KEY-2 written `'`, and periods dropped (D-260).
    ///
    /// - Parameter query: The query.
    /// - Returns: The words; none when the query holds any character other than a letter a to
    ///   z, an apostrophe, a period, or a separator, such as an accented letter, a digit, or a
    ///   symbol even standing alone (D-260, D-279), or when no word is left.
    internal static func words(of query: String) -> [String] {
        // D-279: every character of the query counts, also one in a word with no search key,
        // which the split below drops: no guess is built on a dropped character.
        guard query.allSatisfy(isRead) else {
            return []
        }
        var words: [String] = []
        for typed in SpellingKeys.typedWords(query) {
            var word = ""
            for character in typed.lowercased() {
                if SpellingKeys.isPeriod(character) {
                    continue
                }
                if SpellingKeys.isApostrophe(character) {
                    word.append(apostrophe)
                } else if letters.contains(character) {
                    word.append(character)
                } else {
                    return []
                }
            }
            if word.contains(where: letters.contains) {
                words.append(word)
            }
        }
        return words
    }

    /// Whether the small model can be given a query with this character (REQ-FB-2, D-279).
    ///
    /// - Parameter character: A character of the query.
    /// - Returns: True for a letter a to z in either case, an apostrophe of P-KEY-2, a period,
    ///   and a separator of REQ-KEY-5.
    private static func isRead(_ character: Character) -> Bool {
        if SpellingKeys.isPeriod(character) || SpellingKeys.isApostrophe(character) {
            return true
        }
        let small = character.lowercased()
        if small.count == 1, let letter = small.first, letters.contains(letter) {
            return true
        }
        return isSeparator(character)
    }

    /// Whether a character parts a query's words (REQ-KEY-5).
    ///
    /// The rule lives in `SpellingKeys` alone (REQ-ARCH-2), so it is asked: a letter on each side
    /// of the character makes two tokens only when the character parts them.
    ///
    /// - Parameter character: A character that is no letter, apostrophe, or period.
    /// - Returns: True for a space, a hyphen of P-KEY-5, a comma, and a slash.
    private static func isSeparator(_ character: Character) -> Bool {
        SpellingKeys.tokens(probeLetter + String(character) + probeLetter).count == partedTokens
    }
}
