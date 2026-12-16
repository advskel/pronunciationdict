import PronounceKit

/// How a spelling is written beyond what its merge key keeps: its accents, and whether it is in
/// capitals only.
///
/// Two entries with one merge key, kind, and context differ in it: a word in capitals only
/// stands apart from the small-letter word (D-189, D-207), and an accented spelling from the
/// plain one (D-227), when they share no American pronunciation.
internal struct SpellingForm: Sendable, Hashable {
    /// The form of the entry nothing is set apart from: plain letters, in any capitals.
    internal static let main = Self(accents: "", isCapitalsOnly: false)

    /// The fewest letters a spelling in capitals only has (D-146, D-189).
    private static let shortestCapitals = 2

    /// The accented spelling's letters and digits in small letters, or no text for a plain one.
    ///
    /// It is compared as Swift compares text, so a letter composed with its accent and the same
    /// letter followed by the accent are one form; the entry's spelling is chosen later, among
    /// exact texts (REQ-MRG-8, R1-47).
    internal let accents: String

    /// Whether it is the form of the words in capitals only that stand apart (D-189).
    internal let isCapitalsOnly: Bool

    /// A spelling's letters and digits in small letters, with its accents (D-227).
    ///
    /// The apostrophes of P-KEY-2 are made plain first, as a merge key does, so that none of
    /// them counts as a letter; `PronounceKit` knows which they are (REQ-PIPE-4).
    ///
    /// - Parameter spelling: A spelling.
    /// - Returns: Its letters and digits.
    internal static func letters(of spelling: String) -> String {
        let plain = SpellingKeys.plainApostrophes(spelling).lowercased()
        return String(plain.filter { $0.isLetter || $0.isNumber })
    }

    /// The accents of a spelling: its letters when a search key folds one of them, as it folds
    /// é to e and ß to ss (REQ-KEY-1), and no text when it keeps them all (D-227).
    ///
    /// The folding is `PronounceKit`'s: this only compares the letters with the key
    /// (REQ-PIPE-4).
    ///
    /// - Parameter spelling: A spelling.
    /// - Returns: The spelling's letters in small letters for an accented one, else no text.
    internal static func accents(of spelling: String) -> String {
        let letters = letters(of: spelling)
        return letters == SpellingKeys.searchKey(spelling) ? "" : letters
    }

    /// Whether a spelling is written in capitals only, with at least two letters (D-146, D-189).
    ///
    /// - Parameter spelling: A spelling.
    /// - Returns: True for *NASA*, false for *I* and *Nasa*.
    internal static func isCapitalsOnly(_ spelling: String) -> Bool {
        let letters = spelling.filter(\.isLetter)
        return letters.count >= shortestCapitals && letters.allSatisfy(\.isUppercase)
    }

    /// Whether a spelling has a letter and every letter is a capital (D-223, as D-102 reads
    /// Misaki gold's keys): *NATO*, and the single letter *X*.
    ///
    /// - Parameter spelling: A spelling.
    /// - Returns: True when no letter is a small one.
    internal static func hasOnlyCapitals(_ spelling: String) -> Bool {
        let letters = spelling.filter(\.isLetter)
        return !letters.isEmpty && letters.allSatisfy(\.isUppercase)
    }

    /// Whether a spelling has a capital letter; one without is in small letters (D-207).
    ///
    /// - Parameter spelling: A spelling.
    /// - Returns: True when a letter is a capital.
    internal static func hasCapital(_ spelling: String) -> Bool {
        spelling.contains(where: \.isUppercase)
    }

    /// The form a spelling names among the entries of its key: its accents, and whether it is
    /// in capitals only (D-189, D-227).
    ///
    /// - Parameter spelling: A spelling.
    /// - Returns: The form.
    internal static func of(_ spelling: String) -> Self {
        Self(accents: accents(of: spelling), isCapitalsOnly: isCapitalsOnly(spelling))
    }
}
