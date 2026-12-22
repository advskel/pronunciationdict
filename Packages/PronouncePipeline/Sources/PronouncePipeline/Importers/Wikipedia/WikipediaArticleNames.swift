/// What an article calls its subject before a template, among which the template's spelling is
/// found (REQ-IMP-4, D-165, D-416).
internal struct WikipediaArticleNames {
    /// The bold terms as written, the nearest first.
    internal let raw: [String]

    /// Those that can be read as plain text, a person's title before them (D-204).
    internal let plain: [String]

    /// The abbreviation right before the template, if one stands there (D-416).
    internal let abbreviation: String?
}
