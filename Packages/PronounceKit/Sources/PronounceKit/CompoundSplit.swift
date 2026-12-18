/// One way to split a one-word query's search key into the keys of two parts (REQ-WF-4).
public struct CompoundSplit: Sendable, Hashable {
    /// The first part's search key.
    public let first: String

    /// The second part's search key.
    public let second: String

    /// Makes a split.
    ///
    /// - Parameters:
    ///   - first: The first part's key.
    ///   - second: The second part's key.
    public init(first: String, second: String) {
        self.first = first
        self.second = second
    }

    /// The splits of a key whose two parts are keys, each of at least P-WF-2 letters, in the
    /// order REQ-WF-4 tries them (D-246): the split whose less popular part is the most popular
    /// first; then the one whose shorter part is longest; then the first from the left.
    ///
    /// - Parameters:
    ///   - key: The query's search key.
    ///   - popularity: A key's popularity (P-SRCH-7), or nil when there is no such key.
    /// - Returns: The splits, in order.
    public static func ranked(of key: String, popularity: (String) -> Int?) -> [Self] {
        let characters = Array(key)
        let shortest = KitConstants.shortestCompoundPart
        guard characters.count >= shortest + shortest else {
            return []
        }
        // D-246: the rarer part's popularity, highest first; then the shorter part's length,
        // longest first; then the place, from the left.
        var ranked: [(split: Self, order: [Int])] = []
        for place in shortest...(characters.count - shortest) {
            let head = String(characters[..<place])
            let tail = String(characters[place...])
            guard let headPopularity = popularity(head), let tailPopularity = popularity(tail)
            else {
                continue
            }
            let order = [
                -min(headPopularity, tailPopularity), -min(head.count, tail.count), place,
            ]
            ranked.append((Self(first: head, second: tail), order))
        }
        ranked.sort { $0.order.lexicographicallyPrecedes($1.order) }
        return ranked.map(\.split)
    }
}
