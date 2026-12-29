import Foundation

/// The marks of a spelling that say how it is stressed or toned, and not which letters it has.
extension SpellingKeys {
    /// The marks with which a romanization shows stress, length, or tone, which the script it
    /// writes leaves out: the grave, acute, macron, breve, double grave, and inverted breve.
    private static let stressMarks: Set<Unicode.Scalar> = [
        "\u{300}", "\u{301}", "\u{304}", "\u{306}", "\u{30F}", "\u{311}",
    ]

    /// The marks of the four tones of Chinese, which pinyin writes and English does not: the
    /// macron, acute, caron, and grave.
    private static let toneMarks: Set<Unicode.Scalar> = [
        "\u{304}", "\u{301}", "\u{30C}", "\u{300}",
    ]

    /// The marks with which a library ties two letters of a romanization that are one letter in the
    /// script it writes: *Li︠u︡ben* for Любен.
    private static let ties: Set<Unicode.Scalar> = ["\u{FE20}", "\u{FE21}", "\u{361}"]

    /// A spelling without some of its marks.
    ///
    /// - Parameters:
    ///   - marks: The marks.
    ///   - spelling: The spelling.
    /// - Returns: The spelling, its other marks kept.
    private static func without(_ marks: Set<Unicode.Scalar>, _ spelling: String) -> String {
        let scalars = spelling.decomposedStringWithCanonicalMapping.unicodeScalars
        return String(String.UnicodeScalarView(scalars.filter { !marks.contains($0) }))
            .precomposedStringWithCanonicalMapping
    }

    /// A romanization without its marks of stress, length, and tone: *Čajkóvskij* is *Čajkovskij*
    /// (REQ-MRG-13, D-521).
    ///
    /// - Parameter spelling: The spelling.
    /// - Returns: The spelling, its other marks kept.
    public static func withoutStress(_ spelling: String) -> String {
        without(stressMarks, spelling)
    }

    /// A Chinese name in pinyin without the marks of its tones: *Xiù* is *Xiu*, and *Lǚ* is *Lü*
    /// (REQ-MRG-8, D-512).
    ///
    /// - Parameter spelling: The spelling.
    /// - Returns: The spelling, its other marks kept.
    public static func withoutTones(_ spelling: String) -> String { without(toneMarks, spelling) }

    /// A romanized name without a library's ties, which nobody else writes: *Li︠u︡ben* is *Liuben*
    /// (REQ-MRG-8, D-521).
    ///
    /// - Parameter spelling: The spelling.
    /// - Returns: The spelling, its other marks kept.
    public static func withoutTies(_ spelling: String) -> String { without(ties, spelling) }

    /// A spelling as it is compared with a text that someone typed: without its accents when the
    /// text has none, which says nothing of them, since few people type them (REQ-FLOW-4, D-460).
    ///
    /// - Parameters:
    ///   - spelling: The spelling: *Muñoz*, *pâté*.
    ///   - text: The text.
    /// - Returns: The spelling, or *Munoz* beside "munoz".
    public static func compared(_ spelling: String, with text: String) -> String {
        withoutAccents(text) == text ? withoutAccents(spelling) : spelling
    }
}
