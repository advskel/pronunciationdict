import PronounceKit

/// The Census name lists as the merge looks spellings up in them (REQ-IMP-5, REQ-ENT-6,
/// REQ-IDX-2, D-108).
internal struct NameLists: Sendable {
    /// The apostrophes a spelling may hold (P-KEY-2).
    private static let apostrophes: Set<Character> = ["'", "’", "‘", "ʼ", "`", "´"]

    /// The letter that ends a possessive after its apostrophe.
    private static let possessiveLetter: Character = "s"

    /// The period of an abbreviation.
    private static let period: Character = "."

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

    /// Whether a spelling is never looked up (D-108).
    ///
    /// That is a possessive such as *all's*, a clipped word such as *'bout* or *walkin'*, or a
    /// spelling with a period.
    ///
    /// - Parameter spelling: A spelling.
    /// - Returns: True when the lists are not searched for it.
    private static func isNeverFound(_ spelling: String) -> Bool {
        guard let first = spelling.first, let last = spelling.last else {
            return true
        }
        let beforeLast = spelling.dropLast().last
        let isPossessive = last == possessiveLetter && beforeLast.map(apostrophes.contains) == true
        return apostrophes.contains(first) || apostrophes.contains(last) || isPossessive
            || spelling.contains(period)
    }

    /// Looks a spelling up by its search key (D-108).
    ///
    /// - Parameter spelling: A spelling.
    /// - Returns: Its ranks, or nil when neither list has it or it is never looked up.
    internal func ranks(of spelling: String) -> NameRanks? {
        Self.isNeverFound(spelling) ? nil : ranks[SpellingKeys.searchKey(spelling)]
    }
}
