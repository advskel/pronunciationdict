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
                    SELECT spelling, kind, context, sound, entries, added_at FROM favorite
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
                    sound: try row.decode(String.self, forColumn: "sound"),
                    entries: try row.decode(String.self, forColumn: "entries"),
                    addedAt: try row.decode(String.self, forColumn: "added_at"))
            }
        }
    }

    /// Adds a favorite, or replaces the copy of one with the same spelling, kind, context, and
    /// sound and moves it to the top (REQ-USR-2, D-251, D-419).
    ///
    /// - Parameter favorite: The favorite.
    /// - Throws: `UserStoreError.database`.
    public func addFavorite(_ favorite: NewFavorite) async throws(UserStoreError) {
        try await write { database in
            let newest = try String.fetchOne(database, sql: Self.newestAdded)
            try database.execute(
                sql: """
                    INSERT INTO favorite (spelling, kind, context, sound, entries, added_at)
                    VALUES (?, ?, ?, ?, ?, ?)
                    ON CONFLICT (spelling, kind, context, sound) DO UPDATE SET
                        entries = excluded.entries, added_at = excluded.added_at
                    """,
                arguments: [
                    favorite.spelling, favorite.kind.code, favorite.context, favorite.sound,
                    favorite.entries, UserTime.text(of: favorite.date, after: newest),
                ])
        }
    }

    /// Removes a favorite (REQ-UI-17).
    ///
    /// - Parameters:
    ///   - spelling: Its spelling.
    ///   - kind: Its kind.
    ///   - context: Its context.
    ///   - sound: The IPA of its sound, or empty, as its row has it.
    /// - Throws: `UserStoreError.database`.
    public func removeFavorite(spelling: String, kind: EntryKind, context: String, sound: String)
        async throws(UserStoreError)
    {
        try await write { database in
            try database.execute(
                sql: """
                    DELETE FROM favorite
                    WHERE spelling = ? AND kind = ? AND context = ? AND sound = ?
                    """,
                arguments: [spelling, kind.code, context, sound])
        }
    }
}
