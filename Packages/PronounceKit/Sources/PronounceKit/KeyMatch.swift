/// One key the matcher found for a query, with what it costs (REQ-SRCH-2).
public struct KeyMatch: Sendable, Hashable {
    /// The key's place in the `SearchKeyList`.
    public let index: Int

    /// What the key costs, in half-points of P-SRCH-4: 0 for a key that starts with the query,
    /// 2 for one full edit.
    public let cost: Int

    /// The text the suggestion shows (REQ-IDX-4).
    public let text: String

    /// Makes a match.
    ///
    /// - Parameters:
    ///   - index: The key's place in the list.
    ///   - cost: What it costs, in half-points.
    ///   - text: The text shown.
    public init(index: Int, cost: Int, text: String) {
        self.index = index
        self.cost = cost
        self.text = text
    }
}
