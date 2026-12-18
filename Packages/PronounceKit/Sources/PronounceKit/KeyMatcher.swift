/// Finds the search keys that a query typed so far could be the start of, as suggestions
/// (`07` §2, REQ-SRCH-2, REQ-SRCH-3).
///
/// It works on the folded query, its search key (REQ-KEY-1), over Unicode code points. Keys
/// that start with it cost nothing; keys whose beginning is within the edits that P-SRCH-3
/// allows cost what P-SRCH-4 charges for their cheapest beginning (D-236). Both kinds are found
/// separately, so that full-text matches can stand between them (D-237).
public struct KeyMatcher: Sendable {
    /// The keys.
    private let list: SearchKeyList

    /// Makes a matcher over a key list.
    ///
    /// - Parameter list: The keys, in code-point order.
    public init(list: SearchKeyList) {
        self.list = list
    }

    /// The edits P-SRCH-3 allows a query: none for one or two letters and digits in its search
    /// key, one for three or four, two for five or more (D-236).
    ///
    /// - Parameter query: What the user typed.
    /// - Returns: The number of edits.
    public static func allowedEdits(for query: String) -> Int {
        let length = SpellingKeys.searchKey(query).count
        if length >= KitConstants.twoEditLength {
            return KitConstants.mostEdits
        }
        return length >= KitConstants.oneEditLength ? 1 : 0
    }

    /// The keys that start with a query's search key, best first: by popularity, then length,
    /// then code points (REQ-SRCH-2).
    ///
    /// - Parameters:
    ///   - query: What the user typed.
    ///   - count: The most matches to give.
    ///   - skipping: Texts already listed, which are not given again (D-237).
    /// - Returns: The matches, each text once, all of cost 0; none when the search key is empty.
    public func prefixMatches(of query: String, count: Int, skipping: Set<String> = [])
        -> [KeyMatch]
    {
        let key = Array(SpellingKeys.searchKey(query).utf8)
        guard !key.isEmpty else {
            return []
        }
        var picks = MatchPicks(list: list, capacity: count, skipping: skipping)
        for index in prefixRange(of: key) {
            if index.isMultiple(of: TypoWalk.cancellationInterval), Task.isCancelled {
                return []
            }
            picks.consider(index, cost: 0)
        }
        return picks.matches
    }

    /// The keys that do not start with a query's search key but have a beginning within the
    /// edits P-SRCH-3 allows, best first: by cost, then popularity, then length, then code
    /// points (REQ-SRCH-2, REQ-SRCH-3, D-236).
    ///
    /// A cancelled task gets no matches (REQ-SRCH-5).
    ///
    /// - Parameters:
    ///   - query: What the user typed.
    ///   - count: The most matches to give.
    ///   - skipping: Texts already listed, which are not given again (D-237).
    /// - Returns: The matches, each text once; none when no edit is allowed.
    public func typoMatches(of query: String, count: Int, skipping: Set<String> = [])
        -> [KeyMatch]
    {
        let key = SpellingKeys.searchKey(query)
        let edits = Self.allowedEdits(for: query)
        guard edits > 0, count > 0 else {
            return []
        }
        var walk = TypoWalk(
            list: list,
            query: key.unicodeScalars.map(\.value),
            edits: edits,
            picks: MatchPicks(list: list, capacity: count, skipping: skipping)
        )
        return walk.run()
    }

    /// The places of the keys that start with some bytes.
    ///
    /// - Parameter prefix: The bytes.
    /// - Returns: The places, a run of the list.
    private func prefixRange(of prefix: [UInt8]) -> Range<Int> {
        let lower = list.firstIndex(in: 0..<list.count) { index in
            !list.keyBytes(at: index).lexicographicallyPrecedes(prefix)
        }
        let upper = list.firstIndex(in: lower..<list.count) { index in
            !list.keyBytes(at: index).starts(with: prefix)
        }
        return lower..<upper
    }
}
