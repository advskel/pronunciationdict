/// One row of `recent`: a submitted query that gave a result (REQ-USR-1).
public struct RecentSearch: Sendable, Hashable {
    /// The query's search key (REQ-KEY-1), which a later query with the same key replaces.
    public let key: String

    /// The query as typed (D-253).
    public let query: String

    /// When it was last submitted, in ISO 8601 UTC (REQ-USR-4).
    public let usedAt: String

    /// Makes a row.
    ///
    /// - Parameters:
    ///   - key: The search key.
    ///   - query: The query as typed.
    ///   - usedAt: When it was last submitted.
    public init(key: String, query: String, usedAt: String) {
        self.key = key
        self.query = query
        self.usedAt = usedAt
    }
}
