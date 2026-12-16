/// One template of a lead's wikitext, such as `{{IPAc-en|k|ɒ|tʃ}}` (`05` §3).
internal struct WikiTemplate: Sendable, Hashable {
    /// The template's name as written, trimmed.
    internal let name: String

    /// Its positional parameters, untrimmed, in order.
    internal let positional: [String]

    /// Its named parameters, each name trimmed and lowercased, each value trimmed.
    internal let named: [String: String]

    /// Where it starts in the lead, in characters.
    internal let start: Int

    /// How many templates enclose it.
    internal let depth: Int

    /// The name of the outermost template that encloses it, if any.
    internal let outermost: String?

    /// The named parameter it stands in, of the nearest infobox that encloses it or else of its
    /// outermost template, its name trimmed and in small letters with underscores as spaces; nil
    /// for an outermost template or one in a positional parameter (D-203).
    internal var field: String?

    /// The name folded for comparison: small letters, underscores as spaces, single spaces.
    internal var key: String {
        Self.fold(name)
    }

    /// Folds a template's name for comparison, as MediaWiki compares names.
    ///
    /// - Parameter name: The name.
    /// - Returns: Small letters, with underscores as spaces and runs of spaces as one.
    internal static func fold(_ name: String) -> String {
        name.lowercased().replacing("_", with: " ").split(separator: " ").joined(separator: " ")
    }
}
