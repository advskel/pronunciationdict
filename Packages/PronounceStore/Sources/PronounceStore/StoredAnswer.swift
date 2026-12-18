/// A saved answer as the phone keeps it (REQ-USR-3): what the models gave for a query.
public struct StoredAnswer: Sendable, Hashable {
    /// The query's search key.
    public let key: String

    /// The query as typed.
    public let query: String

    /// The records, as `PronounceFlow` writes them.
    public let records: String

    /// The engines that answered, as `PronounceFlow` writes them.
    public let engines: String

    /// When the answer was last changed, in ISO 8601 UTC.
    public let updatedAt: String

    /// When the answer was last saved or shown (D-262), in ISO 8601 UTC.
    public let usedAt: String

    /// Makes a row.
    ///
    /// - Parameters:
    ///   - key: The search key.
    ///   - query: The query as typed.
    ///   - records: The records.
    ///   - engines: The engines.
    ///   - updatedAt: When it was last changed.
    ///   - usedAt: When it was last used.
    public init(
        key: String,
        query: String,
        records: String,
        engines: String,
        updatedAt: String,
        usedAt: String
    ) {
        self.key = key
        self.query = query
        self.records = records
        self.engines = engines
        self.updatedAt = updatedAt
        self.usedAt = usedAt
    }
}
