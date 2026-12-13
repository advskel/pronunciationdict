/// The values of `docs/spec/00-parameters.md` that PronounceKit uses, each cited by its ID
/// (REQ-ARCH-6).
internal enum KitConstants {
    /// P-KEY-1: the letters replaced before marks are stripped.
    ///
    /// Each is matched in either case (D-72); the keys are small letters.
    internal static let foldedLetters: [Character: String] = [
        "ß": "ss", "æ": "ae", "œ": "oe", "ø": "o", "đ": "d", "ð": "d", "þ": "th", "ł": "l",
        "ı": "i",
    ]

    /// P-KEY-2: the apostrophes, deleted from a search key and written `'` in a merge key.
    internal static let apostrophes: Set<Character> = ["'", "’", "‘", "ʼ", "`", "´"]

    /// P-KEY-2: the period, deleted from a search key.
    internal static let period: Character = "."

    /// P-KEY-3: the letters of the alternate spelling key.
    ///
    /// Each is matched in either case (D-72); the keys are small letters.
    internal static let alternateLetters: [Character: String] = ["ä": "ae", "ö": "oe", "ü": "ue"]

    /// P-KEY-5: the hyphens of a merge key and of a query's tokens (D-73).
    ///
    /// They are the hyphen-minus, the Unicode hyphens and dashes, and the minus sign. Every
    /// Unicode space counts as a space.
    internal static let hyphens: Set<Character> = [
        "-", "\u{2010}", "\u{2011}", "\u{2012}", "\u{2013}", "\u{2014}", "\u{2015}", "\u{2212}",
    ]

    /// P-ENT-6: the longest original-language pronunciation, in characters as a reader sees them
    /// (D-83).
    internal static let longestOriginalIPA = 64
}
