import PronounceKit

/// The words of a person's full name that are names (D-494).
internal enum PersonName {
    /// The marks that part the words of a name, as white space of every kind does: some names hold
    /// a tab or a line break.
    private static let separators: Set<Character> = [
        "-", "\u{2010}", "\u{2011}", "\u{2012}", "\u{2013}", "\u{2014}",
        "\u{2212}", "/", "_", "&", ";", ":",
    ]

    /// The marks left out at a word's ends.
    private static let ends: Set<Character> = [
        ".", "'", "\u{2019}", "\u{2018}", "`", "\u{B4}", "*",
    ]

    /// Titles, degrees, and the small words between names, by their search keys.
    private static let others: Set<String> = [
        "jr", "sr", "dr", "prof", "mr", "mrs", "ms", "md", "phd", "msc", "bsc", "mph", "dds",
        "esq", "ii", "iii", "iv", "the", "of", "and", "for", "de", "la", "van", "von", "der",
        "den", "del", "di", "da", "du", "le", "el", "al", "bin", "ibn", "bint", "abu",
    ]

    /// The letters of a search key that a name may have.
    private static let letters = UInt8(ascii: "a")...UInt8(ascii: "z")

    /// The most words of a full name that is read; longer ones are lists or titles.
    private static let mostWords = 6

    /// The most characters of one.
    private static let mostCharacters = 70

    /// The fewest letters of a word written in capitals only, since shorter ones are initials.
    private static let fewestCapitals = 4

    /// The words.
    ///
    /// A name of one word is none: it is often a group, a place, or a broken name.
    ///
    /// - Parameter full: The full name.
    /// - Returns: Each name in it once, by its search key, spelled as it is there; one in capitals
    ///   only with its first letter alone as one.
    internal static func words(of full: String) -> [(key: String, spelling: String)] {
        let bare = full.replacing(
            /\(.*?\)|\[.*?\]|["\u{201C}\u{201D}\u{201E}].*?["\u{201C}\u{201D}]/, with: ""
        )
        .prefix { $0 != "," }
        guard full.count <= mostCharacters,
            bare.split(whereSeparator: \.isWhitespace).count <= mostWords
        else {
            return []
        }
        let isCapitals = !bare.contains(where: \.isLowercase)
        var seen: Set<String> = []
        var words: [(key: String, spelling: String)] = []
        for part in bare.split(whereSeparator: { $0.isWhitespace || separators.contains($0) }) {
            guard let word = word(part, isCapitals: isCapitals) else {
                continue
            }
            let key = SpellingKeys.searchKey(word)
            if key.utf8.count > 1, key.utf8.allSatisfy(letters.contains),
                !others.contains(key), seen.insert(key).inserted
            {
                words.append((key, word))
            }
        }
        return words.count > 1 ? words : []
    }

    /// One word as a name is written.
    ///
    /// - Parameters:
    ///   - part: The word.
    ///   - isCapitals: Whether the full name is in capitals only.
    /// - Returns: The word, or nil for initials, a word with a digit, or one in small letters.
    private static func word(_ part: Substring, isCapitals: Bool) -> String? {
        var word = part.drop(while: ends.contains)
        while let last = word.last, ends.contains(last) {
            word.removeLast()
        }
        guard word.count > 1, !word.contains(where: { $0 == "." || $0.isNumber }) else {
            return nil
        }
        if isCapitals {
            return word.count < fewestCapitals
                ? nil : word.prefix(1) + word.dropFirst().lowercased()
        }
        guard word.first?.isUppercase == true, word.contains(where: \.isLowercase) else {
            return nil
        }
        return String(word)
    }
}
