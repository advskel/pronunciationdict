import PronounceKit

/// What the full-text table holds and how a query is matched against it (REQ-DB-6, REQ-READ-3,
/// D-90).
internal enum FullText {
    /// Whether an entry is in the full-text table: it has a context or a spelling of more than one
    /// word, a `fiction` entry counting as one without a context (REQ-DB-6, D-395).
    ///
    /// - Parameter entry: The entry.
    /// - Returns: True when the entry is indexed.
    internal static func indexes(_ entry: Entry) -> Bool {
        !entry.isPlain || SpellingKeys.tokens(entry.spelling).count > 1
    }

    /// The text the context column holds for an entry: its context's folded words, or nothing
    /// for a `fiction` entry, whose context is its series, so that a search for a series does
    /// not return everything in it (REQ-DB-6, D-395).
    ///
    /// - Parameter entry: The entry.
    /// - Returns: The folded words, joined by spaces.
    internal static func contextText(of entry: Entry) -> String {
        entry.isPlain ? "" : columnText(entry.context)
    }

    /// The text a column holds: the folded words of a spelling or a context, not the text as
    /// displayed (D-90).
    ///
    /// - Parameter text: A spelling or a context.
    /// - Returns: The folded words, joined by spaces.
    internal static func columnText(_ text: String) -> String {
        SpellingKeys.fullTextWords(text).joined(separator: " ")
    }

    /// The full-text expression for a query: each token quoted and matched as a prefix, so that
    /// full-text syntax in the query stays data (REQ-READ-3, REQ-SEC-4).
    ///
    /// - Parameter query: What the user typed.
    /// - Returns: The expression, or nil when the query has no token (REQ-KEY-2).
    internal static func expression(for query: String) -> String? {
        let tokens = SpellingKeys.tokens(query)
        guard !tokens.isEmpty else {
            return nil
        }
        return tokens.map { "\"" + $0.replacingOccurrences(of: "\"", with: "\"\"") + "\"*" }
            .joined(separator: " ")
    }
}
