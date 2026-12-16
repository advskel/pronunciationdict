/// Gives VOA's names their capitals (D-171).
///
/// VOA writes most names in capitals only. A word in capitals only takes D-107's capitals (the
/// first letter of the word and of each part after a hyphen, and the letter after P-ENT-7's O',
/// D', and Mc) and a capital after a period, with small letters elsewhere: *ABBAS* gives *Abbas*,
/// *V.K.* stays *V.K.*. A word VOA writes with a small letter is kept as written.
internal enum VOACapitals {
    /// The character after which a letter is a capital, as in initials.
    private static let period: Character = "."

    /// A name with its capitals.
    ///
    /// - Parameter name: The name as VOA writes it.
    /// - Returns: The name with each word's capitals.
    internal static func capitalized(_ name: String) -> String {
        name.split(separator: " ", omittingEmptySubsequences: false)
            .map { word in
                word.contains(where: \.isLowercase) ? String(word) : capitalizedWord(String(word))
            }
            .joined(separator: " ")
    }

    /// One word in capitals only, with D-107's capitals and one after each period.
    ///
    /// - Parameter word: The word.
    /// - Returns: The word.
    private static func capitalizedWord(_ word: String) -> String {
        var result = ""
        var isAfterPeriod = false
        for character in NameCapitals.capitalized(word.lowercased()) {
            result += isAfterPeriod ? character.uppercased() : String(character)
            isAfterPeriod = character == period
        }
        return result
    }
}
