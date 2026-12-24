import PronounceKit

/// One headword the dictionary lacks, as `compare` writes it for `gaps` (REQ-GEN-1, D-446).
internal struct MissingHeadword: Sendable, Hashable {
    /// The first line of the file: the names of its fields.
    internal static let header = ["spelling", "kind", "group"].joined(separator: "\t")

    /// The spelling, with Wiktionary's capitals.
    internal let spelling: String

    /// Whether Wiktionary has the spelling only as a proper noun.
    internal let isName: Bool

    /// Whether it is a sound without a vowel letter, such as *shh*, whose pronunciation cannot be
    /// written (D-345, D-461).
    internal let isSound: Bool

    /// Its part of the list.
    internal let group: HeadwordGroup

    /// Its rank in the word frequency list, if it is there.
    internal let rank: Int?

    /// Its line of the file.
    internal var text: String {
        let kind: EntryKind = isName ? .name : .word
        return [spelling, kind.code, group.rawValue].joined(separator: "\t")
    }

    /// Whether this headword comes before another: by group, then the most frequent first, then
    /// by code points (REQ-GEN-1).
    ///
    /// - Parameter other: Another headword.
    /// - Returns: True when it comes first.
    internal func precedes(_ other: Self) -> Bool {
        let groups = HeadwordGroup.ordered
        let place = (groups.firstIndex(of: group) ?? 0, rank ?? 0)
        let otherPlace = (groups.firstIndex(of: other.group) ?? 0, other.rank ?? 0)
        return place == otherPlace
            ? spelling.precedesInCodePoints(other.spelling) : place < otherPlace
    }
}
