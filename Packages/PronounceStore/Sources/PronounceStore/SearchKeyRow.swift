/// One row of the `search_key` table: a distinct key, its popularity, the text a suggestion
/// shows for it, and whether the key list in memory has it (REQ-DB-5, REQ-READ-2).
public struct SearchKeyRow: Sendable, Hashable {
    /// The search key (REQ-KEY-1).
    public let key: String

    /// Its popularity, from 1 to 255 (P-SRCH-7).
    public let popularity: Int

    /// The text a suggestion shows (REQ-IDX-4).
    public let display: String

    /// Whether the key list in memory has the key: false for a rare `name` that only the AI
    /// answers give (REQ-IDX-5, D-404), and for a rare headword, of any kind (D-446).
    public let isListed: Bool

    /// Makes a row.
    ///
    /// - Parameters:
    ///   - key: The key.
    ///   - popularity: Its popularity.
    ///   - display: The text shown.
    ///   - isListed: Whether the key list in memory has the key.
    public init(key: String, popularity: Int, display: String, isListed: Bool = true) {
        self.key = key
        self.popularity = popularity
        self.display = display
        self.isListed = isListed
    }
}
