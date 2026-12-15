/// A source word a borrowing link names: its language's code and its spelling (D-148).
internal struct WiktionaryTarget: Hashable, Sendable {
    /// What separates a code of Wiktionary's own from its main language's, as in `es-MX`.
    private static let codeSeparator: Character = "-"

    /// The language's Wiktionary code.
    internal let language: String

    /// The spelling.
    internal let word: String

    /// The targets a link is looked up under: its language as written, then the part before the
    /// first hyphen (D-148).
    ///
    /// - Parameter link: The link.
    /// - Returns: One or two targets, in that order.
    internal static func lookups(of link: WiktionaryLink) -> [Self] {
        let written = Self(language: link.language, word: link.word)
        guard let separator = link.language.firstIndex(of: codeSeparator) else {
            return [written]
        }
        return [written, Self(language: String(link.language[..<separator]), word: link.word)]
    }
}
