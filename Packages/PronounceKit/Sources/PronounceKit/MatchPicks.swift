/// The best matches seen so far, each text once, in the order of REQ-SRCH-2: by cost, then
/// popularity, then length, then code points (D-236).
///
/// A match whose text is already held keeps the better of the two, and a match whose text is to
/// be skipped is never held (D-237).
internal struct MatchPicks {
    /// The list the matches come from.
    internal let list: SearchKeyList

    /// The most matches held.
    private let capacity: Int

    /// The texts already listed elsewhere, which are never held.
    private let skipping: Set<String>

    /// The matches held, best first.
    internal private(set) var matches: [KeyMatch] = []

    /// The cost of the worst match held when the picks are full, which a match must not exceed
    /// to be held; nil while there is room.
    internal var worstCost: Int? {
        matches.count < capacity ? nil : matches.last?.cost
    }

    /// Makes empty picks.
    ///
    /// - Parameters:
    ///   - list: The list the matches come from.
    ///   - capacity: The most matches held.
    ///   - skipping: The texts never held.
    internal init(list: SearchKeyList, capacity: Int, skipping: Set<String>) {
        self.list = list
        self.capacity = capacity
        self.skipping = skipping
    }

    /// Considers a key at a cost.
    ///
    /// - Parameters:
    ///   - index: The key's place in the list.
    ///   - cost: What it costs, in half-points.
    internal mutating func consider(_ index: Int, cost: Int) {
        guard capacity > 0 else {
            return
        }
        if matches.count == capacity, let worst = matches.last,
            !precedes(index, cost, worst.index, worst.cost)
        {
            return
        }
        let text = list.display(at: index)
        guard !skipping.contains(text) else {
            return
        }
        if let held = matches.firstIndex(where: { $0.text == text }) {
            guard precedes(index, cost, matches[held].index, matches[held].cost) else {
                return
            }
            matches.remove(at: held)
        }
        let place =
            matches.firstIndex { !precedes($0.index, $0.cost, index, cost) } ?? matches.count
        matches.insert(KeyMatch(index: index, cost: cost, text: text), at: place)
        if matches.count > capacity {
            matches.removeLast()
        }
    }

    /// Whether one key at a cost ranks before another (REQ-SRCH-2, D-236).
    ///
    /// - Parameters:
    ///   - first: The first key's place.
    ///   - firstCost: Its cost.
    ///   - second: The second key's place.
    ///   - secondCost: Its cost.
    /// - Returns: True when the first ranks first.
    private func precedes(_ first: Int, _ firstCost: Int, _ second: Int, _ secondCost: Int)
        -> Bool
    {
        if firstCost != secondCost {
            return firstCost < secondCost
        }
        let popularity = (list.popularity(at: first), list.popularity(at: second))
        if popularity.0 != popularity.1 {
            return popularity.0 > popularity.1
        }
        let length = (list.keyLength(at: first), list.keyLength(at: second))
        if length.0 != length.1 {
            return length.0 < length.1
        }
        // The list is in code-point order, so the earlier place has the earlier key.
        return first < second
    }
}
