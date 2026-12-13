/// One row of the `search_key` table: a distinct key, its popularity, and the text a suggestion
/// shows for it (REQ-DB-5, REQ-READ-2).
public struct SearchKeyRow: Sendable, Hashable {
    /// The search key (REQ-KEY-1).
    public let key: String

    /// Its popularity, from 1 to 255 (P-SRCH-7).
    public let popularity: Int

    /// The text a suggestion shows (REQ-IDX-4).
    public let display: String

    /// Makes a row.
    ///
    /// - Parameters:
    ///   - key: The key.
    ///   - popularity: Its popularity.
    ///   - display: The text shown.
    public init(key: String, popularity: Int, display: String) {
        self.key = key
        self.popularity = popularity
        self.display = display
    }
}
