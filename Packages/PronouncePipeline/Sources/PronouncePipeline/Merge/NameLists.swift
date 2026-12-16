import PronounceKit

/// The Census name lists as the merge looks spellings up in them (REQ-IMP-5, REQ-ENT-6,
/// REQ-IDX-2, D-108).
internal struct NameLists: Sendable {
    /// The letter that ends a possessive after its apostrophe.
    private static let possessiveLetter: Character = "s"

    /// The ranks of each name, by its search key.
    private let ranks: [String: NameRanks]

    /// Indexes the two lists.
    ///
    /// - Parameters:
    ///   - surnames: The last names, with ranks.
    ///   - givenNames: The first names, with ranks.
    internal init(surnames: [NameListEntry], givenNames: [NameListEntry]) {
        var index: [String: NameRanks] = [:]
        for entry in surnames {
            let key = SpellingKeys.searchKey(entry.name)
            index[key, default: NameRanks()].surname = min(
                index[key]?.surname ?? entry.rank, entry.rank)
        }
        for entry in givenNames {
            let key = SpellingKeys.searchKey(entry.name)
            index[key, default: NameRanks()].given = min(
                index[key]?.given ?? entry.rank, entry.rank)
        }
        ranks = index
    }

    /// Whether a spelling is never looked up (D-108, D-229).
    ///
    /// That is a possessive such as *all's*, a clipped word such as *'bout* or *walkin'*, or an
    /// abbreviation: a spelling with a period that ends it or stands before a letter, such as
    /// *a.m.* or *co.*. A period that ends a word inside a name, as in *St. John*, does not stop
    /// the lookup (D-229). The apostrophes and the period are those of P-KEY-2, which
    /// `PronounceKit` knows (REQ-PIPE-4).
    ///
    /// - Parameter spelling: A spelling.
    /// - Returns: True when the lists are not searched for it.
    private static func isNeverFound(_ spelling: String) -> Bool {
        guard let first = spelling.first, let last = spelling.last else {
            return true
        }
        let beforeLast = spelling.dropLast().last
        let isPossessive =
            last == possessiveLetter && beforeLast.map(SpellingKeys.isApostrophe) == true
        let pairs = zip(spelling, spelling.dropFirst())
        let hasPeriodBeforeLetter = pairs.contains { character, next in
            SpellingKeys.isPeriod(character) && !next.isWhitespace
        }
        return SpellingKeys.isApostrophe(first) || SpellingKeys.isApostrophe(last) || isPossessive
            || hasPeriodBeforeLetter || SpellingKeys.isPeriod(last)
    }

    /// Looks a spelling up by its search key, which has no periods, and then by its alternate
    /// key, so that *Möbius* finds the Census's MOEBIUS (D-108, D-229, REQ-KEY-3).
    ///
    /// - Parameter spelling: A spelling.
    /// - Returns: Its ranks, or nil when neither list has it or it is never looked up.
    internal func ranks(of spelling: String) -> NameRanks? {
        guard !Self.isNeverFound(spelling) else {
            return nil
        }
        return ranks[SpellingKeys.searchKey(spelling)]
            ?? SpellingKeys.alternateKey(spelling).flatMap { ranks[$0] }
    }
}
