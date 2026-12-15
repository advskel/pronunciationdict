/// One Wiktionary template read as a borrowing link: its language, its word, and its
/// romanization (D-148).
internal struct WiktionaryLinkParts: Sendable {
    /// The source language's code as the template writes it.
    internal let language: String

    /// The source word, nil when the template leaves it out.
    internal let word: String?

    /// The romanization the template gives, if any.
    internal let romanization: String?
}
