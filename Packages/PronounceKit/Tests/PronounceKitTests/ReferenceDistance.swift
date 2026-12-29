@testable import PronounceKit

/// A plain, slow statement of what the matcher computes for one key, to check its walk
/// (REQ-SRCH-3, P-SRCH-3, P-SRCH-4, D-236).
internal struct ReferenceDistance {
    /// A cost too high for any match.
    private static let unreachable = Int(Int32.max)

    /// The query's code points.
    private let typed: [Unicode.Scalar]

    /// The key's code points.
    private let letters: [Unicode.Scalar]

    /// The edits allowed.
    private let limit: Int

    /// The cells: the query's first `count` against the key's first `length`, with exactly
    /// `edits` edits, at `table[count][length][edits]`.
    private var table: [[[Int]]]

    /// Prepares the table for a query and a key.
    ///
    /// - Parameters:
    ///   - query: The query, already folded.
    ///   - key: The key.
    private init(query: String, key: String) {
        typed = Array(query.unicodeScalars)
        letters = Array(key.unicodeScalars)
        limit = KeyMatcher.allowedEdits(for: query)
        table = [[[Int]]](
            repeating: [[Int]](
                repeating: [Int](repeating: Self.unreachable, count: limit + 1),
                count: letters.count + 1),
            count: typed.count + 1)
    }

    /// The cheapest cost, in half-points, of a beginning of a key within the allowed edits of a
    /// query, the changed first letter included.
    ///
    /// - Parameters:
    ///   - query: The query, already folded.
    ///   - key: The key.
    /// - Returns: The cost, or nil when no beginning is within the allowed edits.
    internal static func cost(of query: String, beginningOf key: String) -> Int? {
        var distance = Self(query: query, key: key)
        return distance.cheapest(lengths: 1...key.unicodeScalars.count)
    }

    /// The cost, in half-points, of a whole key within the allowed edits of a query, the
    /// changed first letter included, as typo correction on submit counts it (REQ-SRCH-4).
    ///
    /// - Parameters:
    ///   - query: The query, already folded.
    ///   - key: The key.
    /// - Returns: The cost, or nil when the whole key is not within the allowed edits.
    internal static func cost(of query: String, wholeKey key: String) -> Int? {
        var distance = Self(query: query, key: key)
        let length = key.unicodeScalars.count
        return distance.cheapest(lengths: length...length)
    }

    /// Fills the table and gives the cheapest of some beginnings of the key.
    ///
    /// - Parameter lengths: The lengths of the beginnings that count.
    /// - Returns: The cost, or nil when none is within the allowed edits.
    private mutating func cheapest(lengths: ClosedRange<Int>) -> Int? {
        for count in 0...typed.count {
            for length in 0...letters.count {
                for edits in 0...limit {
                    table[count][length][edits] = best(count, length, edits)
                }
            }
        }
        var cheapest = Self.unreachable
        for length in lengths {
            cheapest = min(cheapest, table[typed.count][length].min() ?? Self.unreachable)
        }
        return cheapest < Self.unreachable ? cheapest : nil
    }

    /// One cell of the table, from the cells before it.
    ///
    /// - Parameters:
    ///   - count: How many of the query's code points.
    ///   - length: How many of the key's.
    ///   - edits: How many edits.
    /// - Returns: The cell's cost.
    private func best(_ count: Int, _ length: Int, _ edits: Int) -> Int {
        if count == 0, length == 0 {
            return edits == 0 ? 0 : Self.unreachable
        }
        var cost = Self.unreachable
        let full = KitConstants.editCost
        let cheap = KitConstants.cheapEditCost
        // P-SRCH-4: added by the edit that makes the key's first letter, if it is another; a slip
        // to a neighboring key adds nothing (D-506).
        let changed = letters[0] == typed[0] ? 0 : KitConstants.firstLetterCost
        let first = length == 1 ? changed : 0
        if edits > 0, length > 0 {
            let doubled = length > 1 && letters[length - 1 - 1] == letters[length - 1]
            cost = min(cost, table[count][length - 1][edits - 1] + (doubled ? cheap : full) + first)
        }
        if edits > 0, count > 0 {
            // P-SRCH-4: one of two same letters deleted, the second, after the typed first.
            let place = count - 1
            let doubled = place > 0 && typed[place - 1] == typed[place]
            cost = min(cost, table[count - 1][length][edits - 1] + (doubled ? cheap : full))
        }
        if count > 0, length > 0 {
            let pair = (typed[count - 1], letters[length - 1])
            if pair.0 == pair.1 {
                cost = min(cost, table[count - 1][length - 1][edits] + first)
            } else if edits > 0 {
                let near =
                    KitConstants.keyboardNeighbors[Character(pair.0)]?
                    .unicodeScalars.contains(pair.1) == true
                let price = near ? cheap : full
                let added = near && count == 1 ? 0 : first
                cost = min(cost, table[count - 1][length - 1][edits - 1] + price + added)
            }
        }
        if edits > 0, count > 1, length > 1, typed[count - 1] == letters[length - 1 - 1],
            typed[count - 1 - 1] == letters[length - 1], typed[count - 1] != typed[count - 1 - 1]
        {
            let added = length == 1 + 1 ? changed : 0
            cost = min(cost, table[count - 1 - 1][length - 1 - 1][edits - 1] + cheap + added)
        }
        return min(cost, moved(count, length, edits, changed: changed), Self.unreachable)
    }

    /// The cost of a cell by one letter typed two places from where it belongs (D-507).
    ///
    /// - Parameters:
    ///   - count: How many of the query's code points.
    ///   - length: How many of the key's.
    ///   - edits: How many edits.
    ///   - changed: What a changed first letter adds.
    /// - Returns: The cost, or unreachable when the last three letters are no such slip.
    private func moved(_ count: Int, _ length: Int, _ edits: Int, changed: Int) -> Int {
        let turned = 3
        guard edits > 0, count >= turned, length >= turned else {
            return Self.unreachable
        }
        let slip = Array(typed[count - turned..<count])
        let right = Array(letters[length - turned..<length])
        // The first letter typed last, or the last typed first.
        guard
            slip == Array(right.dropFirst()) + right.prefix(1)
                || slip == right.suffix(1) + Array(right.dropLast())
        else {
            return Self.unreachable
        }
        return table[count - turned][length - turned][edits - 1] + KitConstants.editCost
            + (length == turned ? changed : 0)
    }
}
