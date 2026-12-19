import Foundation

/// A recent search to write, with the moment it was submitted (REQ-USR-1).
public struct NewRecentSearch: Sendable, Hashable {
    /// The query as typed.
    public let query: String

    /// Its search key (REQ-KEY-1).
    public let key: String

    /// When it was submitted.
    public let date: Date

    /// Makes a recent search to write.
    ///
    /// - Parameters:
    ///   - query: The query as typed.
    ///   - key: Its search key.
    ///   - date: When it was submitted.
    public init(query: String, key: String, date: Date) {
        self.query = query
        self.key = key
        self.date = date
    }
}
