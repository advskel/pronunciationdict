/// A source word a borrowing link names: its language's code and its spelling (D-148).
internal struct WiktionaryTarget: Hashable, Sendable {
    /// The language's Wiktionary code.
    internal let language: String

    /// The spelling.
    internal let word: String

    /// The targets a link is looked up under: its language as written, the BCP 47 code P-SRC-1
    /// maps it to, then the same for its part before the first hyphen (D-148, D-219).
    ///
    /// - Parameter link: The link.
    /// - Returns: The targets, in that order.
    internal static func lookups(of link: WiktionaryLink) -> [Self] {
        WiktionaryLanguage.lookups(of: link.language).map { Self(language: $0, word: link.word) }
    }
}
