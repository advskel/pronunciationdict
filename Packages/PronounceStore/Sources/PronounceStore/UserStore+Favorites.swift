import Foundation
import GRDB
import PronounceKit

/// The favorites of the phone's own data (`04` §5, REQ-USR-2, REQ-UI-17).
extension UserStore {
    /// The newest time a favorite was added, after which a new one goes (REQ-USR-2).
    private static let newestAdded = "SELECT MAX(added_at) FROM favorite"

    /// The favorites, newest first (REQ-UI-17), without the rows whose kind this version of the
    /// app does not know, which stay in the file (REQ-USR-2, D-397).
    ///
    /// - Returns: The rows.
    /// - Throws: `UserStoreError.database`.
    public func favorites() async throws(UserStoreError) -> [StoredFavorite] {
        try await read { database in
            let rows = try Row.fetchAll(
                database,
                sql: """
                    SELECT spelling, kind, context, entries, added_at FROM favorite
                    ORDER BY added_at DESC, id DESC
                    """)
            return try rows.compactMap { row in
                let code = try row.decode(String.self, forColumn: "kind")
                guard let kind = EntryKind(code: code) else {
                    // D-397: one such row must not hide the others.
                    return nil
                }
                return StoredFavorite(
                    spelling: try row.decode(String.self, forColumn: "spelling"),
                    kind: kind,
                    context: try row.decode(String.self, forColumn: "context"),
                    entries: try row.decode(String.self, forColumn: "entries"),
                    addedAt: try row.decode(String.self, forColumn: "added_at"))
            }
        }
    }

    /// Adds a favorite, or replaces the copy of one with the same spelling, kind, and context
    /// and moves it to the top (REQ-USR-2, D-251).
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - kind: The kind.
    ///   - context: The context.
    ///   - entries: The copy of the card's entries.
    ///   - date: When it was added.
    /// - Throws: `UserStoreError.database`.
    public func addFavorite(
        spelling: String, kind: EntryKind, context: String, entries: String, at date: Date
    ) async throws(UserStoreError) {
        try await write { database in
            let newest = try String.fetchOne(database, sql: Self.newestAdded)
            try database.execute(
                sql: """
                    INSERT INTO favorite (spelling, kind, context, entries, added_at)
                    VALUES (?, ?, ?, ?, ?)
                    ON CONFLICT (spelling, kind, context) DO UPDATE SET
                        entries = excluded.entries, added_at = excluded.added_at
                    """,
                arguments: [
                    spelling, kind.code, context, entries, UserTime.text(of: date, after: newest),
                ])
        }
    }

    /// Removes a favorite (REQ-UI-17).
    ///
    /// - Parameters:
    ///   - spelling: Its spelling.
    ///   - kind: Its kind.
    ///   - context: Its context.
    /// - Throws: `UserStoreError.database`.
    public func removeFavorite(spelling: String, kind: EntryKind, context: String)
        async throws(UserStoreError)
    {
        try await write { database in
            try database.execute(
                sql: "DELETE FROM favorite WHERE spelling = ? AND kind = ? AND context = ?",
                arguments: [spelling, kind.code, context])
        }
    }
}
