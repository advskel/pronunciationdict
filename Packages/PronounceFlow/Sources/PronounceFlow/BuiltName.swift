import PronounceKit

/// A name or phrase built from its words, and what decides its place among the entries that have
/// the same letters (REQ-FLOW-12, D-489).
internal struct BuiltName: Sendable {
    /// The entry.
    internal let entry: Entry

    /// Whether every word is a Chinese name, said by the table (REQ-WF-7).
    internal let isChinese: Bool

    /// Whether it ends in a numeral said as a rank (REQ-WF-9).
    internal let endsInRank: Bool

    /// Whether an entry spelled with the typed letters is divided otherwise into words, so that
    /// it may be something else: *sushi* for "su shi".
    ///
    /// - Parameters:
    ///   - entry: An entry of the query's search key.
    ///   - typed: The query.
    /// - Returns: False when its spelling or its context has the typed words, or when it was found
    ///   by its context or another spelling.
    internal static func isDividedOtherwise(_ entry: Entry, from typed: String) -> Bool {
        let words = SpellingKeys.tokens(typed)
        return SpellingKeys.searchKey(entry.spelling) == words.joined()
            && SpellingKeys.tokens(entry.spelling) != words
            && SpellingKeys.tokens(entry.context) != words
    }

    /// Whether an entry is no more than the letters of a name: a `name` that only the AI gives,
    /// *Johnlee*, or an asteroid named after someone, *5535 Annefrank*.
    ///
    /// - Parameter entry: An entry divided otherwise than the query.
    /// - Returns: True when it is.
    private static func isWeak(_ entry: Entry) -> Bool {
        switch entry.kind {
        case .name:
            entry.isGeneratedOnly

        case .science:
            entry.context.first?.isNumber == true

        default:
            false
        }
    }

    /// Whether the name comes before the entries that have its letters but not its words
    /// (REQ-FLOW-12, D-489).
    ///
    /// - Parameter entries: The entries of the query's search key, all divided otherwise.
    /// - Returns: True for "su shi", *Osman I*, and *John Lee*; false for "mac book".
    internal func comesBefore(_ entries: [Entry]) -> Bool {
        isChinese || endsInRank || entries.allSatisfy(Self.isWeak)
    }
}
