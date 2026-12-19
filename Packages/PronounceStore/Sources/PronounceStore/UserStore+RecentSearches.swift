import Foundation
import GRDB

/// Recent searches written together (`04` §5, REQ-USR-1, D-276).
extension UserStore {
    /// Writes one recent search after the newest stored, replacing any row with its key
    /// (REQ-USR-1, REQ-USR-4).
    ///
    /// - Parameters:
    ///   - query: The query as typed.
    ///   - key: Its search key.
    ///   - date: When it was submitted.
    ///   - database: The connection, inside a write.
    /// - Throws: A database error.
    internal static func keep(_ query: String, key: String, at date: Date, in database: Database)
        throws
    {
        let newest = try String.fetchOne(database, sql: "SELECT MAX(used_at) FROM recent")
        try database.execute(
            sql: """
                INSERT INTO recent (key, query, used_at) VALUES (?, ?, ?)
                ON CONFLICT (key) DO UPDATE SET query = excluded.query,
                    used_at = excluded.used_at
                """,
            arguments: [key, query, UserTime.text(of: date, after: newest)])
    }

    /// Keeps only the newest P-SRCH-8 recent searches (REQ-USR-1).
    ///
    /// - Parameter database: The connection, inside a write.
    /// - Throws: A database error.
    internal static func trimRecentSearches(in database: Database) throws {
        try database.execute(
            sql: """
                DELETE FROM recent WHERE key NOT IN
                    (SELECT key FROM recent ORDER BY used_at DESC, key LIMIT ?)
                """,
            arguments: [StoreConstants.recentSearchLimit])
    }

    /// Writes several recent searches in one transaction, in the order given: the rows with
    /// their keys are taken out first, then each is written after the newest stored, and only
    /// the newest P-SRCH-8 are kept (REQ-USR-1, REQ-USR-4, D-276).
    ///
    /// A query whose model answer came late goes first, and the searches submitted after it
    /// follow, so each keeps its place; a failure writes none of them.
    ///
    /// - Parameter searches: The searches, oldest first.
    /// - Throws: `UserStoreError.database`.
    public func addRecentSearches(_ searches: [NewRecentSearch]) async throws(UserStoreError) {
        try await write { database in
            for search in searches {
                try database.execute(
                    sql: "DELETE FROM recent WHERE key = ?", arguments: [search.key])
            }
            for search in searches {
                try Self.keep(search.query, key: search.key, at: search.date, in: database)
            }
            try Self.trimRecentSearches(in: database)
        }
    }
}
