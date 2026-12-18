import PronounceKit

/// The words of a query as the small model is given them (REQ-FB-2, D-260).
internal enum SmallModelWords {
    /// The letters the small model is given, besides the apostrophe.
    private static let letters = Set("abcdefghijklmnopqrstuvwxyz")

    /// The apostrophe the small model reads.
    private static let apostrophe: Character = "'"

    /// The words: split as a query's tokens are (REQ-KEY-5), lowercased, every apostrophe of
    /// P-KEY-2 written `'`, and periods dropped (D-260).
    ///
    /// - Parameter query: The query.
    /// - Returns: The words; none when a word holds any other character, such as an accented
    ///   letter or a digit (D-260), or no word is left.
    internal static func words(of query: String) -> [String] {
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
}
