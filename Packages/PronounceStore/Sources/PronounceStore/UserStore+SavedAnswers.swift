import Foundation
import GRDB

/// The saved answers (REQ-USR-3, REQ-SAVE-1 to -3).
extension UserStore {
    /// The newest time an answer was saved or shown, after which a new one goes (D-262).
    private static let newestUse = "SELECT MAX(used_at) FROM saved_answer"

    /// The saved answer under a search key, if there is one.
    ///
    /// - Parameter key: The search key.
    /// - Returns: The row, or nil.
    /// - Throws: `UserStoreError.database`.
    public func savedAnswer(key: String) async throws(UserStoreError) -> StoredAnswer? {
        try await read { database in
            guard
                let row = try Row.fetchOne(
                    database,
                    sql: """
                        SELECT key, query, records, engines, updated_at, used_at
                        FROM saved_answer WHERE key = ?
                        """,
                    arguments: [key])
            else {
                return nil
            }
            return StoredAnswer(
                key: try row.decode(String.self, forColumn: "key"),
                query: try row.decode(String.self, forColumn: "query"),
                records: try row.decode(String.self, forColumn: "records"),
                engines: try row.decode(String.self, forColumn: "engines"),
                updatedAt: try row.decode(String.self, forColumn: "updated_at"),
                usedAt: try row.decode(String.self, forColumn: "used_at"))
        }
    }

    /// Saves an answer, replacing any under its key, as just used; only the P-FB-5 most
    /// recently used are kept (REQ-SAVE-1, REQ-USR-3, D-262).
    ///
    /// - Parameters:
    ///   - key: The query's search key.
    ///   - query: The query as typed.
    ///   - records: The records.
    ///   - engines: The engines that answered.
    ///   - date: When it was saved.
    /// - Throws: `UserStoreError.database`.
    public func saveAnswer(
        key: String, query: String, records: String, engines: String, at date: Date
    ) async throws(UserStoreError) {
        try await write { database in
            let newest = try String.fetchOne(database, sql: Self.newestUse)
            let time = UserTime.text(of: date, after: newest)
            try database.execute(
                sql: """
                    INSERT INTO saved_answer (key, query, records, engines, updated_at, used_at)
                    VALUES (?, ?, ?, ?, ?, ?)
                    ON CONFLICT (key) DO UPDATE SET query = excluded.query,
                        records = excluded.records, engines = excluded.engines,
                        updated_at = excluded.updated_at, used_at = excluded.used_at
                    """,
                arguments: [key, query, records, engines, time, time])
            // P-FB-5, D-262: the least recently used go first.
            try database.execute(
                sql: """
                    DELETE FROM saved_answer WHERE key NOT IN
                        (SELECT key FROM saved_answer ORDER BY used_at DESC, key LIMIT ?)
                    """,
                arguments: [StoreConstants.savedAnswerLimit])
        }
    }

    /// Marks a saved answer used, as step 6 shows it (D-262).
    ///
    /// - Parameters:
    ///   - key: Its search key.
    ///   - date: When it was shown.
    /// - Throws: `UserStoreError.database`.
    public func markAnswerUsed(key: String, at date: Date) async throws(UserStoreError) {
        try await write { database in
            let newest = try String.fetchOne(database, sql: Self.newestUse)
            try database.execute(
                sql: "UPDATE saved_answer SET used_at = ? WHERE key = ?",
                arguments: [UserTime.text(of: date, after: newest), key])
        }
    }

    /// The search keys of every saved answer, in code-point order.
    ///
    /// - Returns: The keys.
    /// - Throws: `UserStoreError.database`.
    public func savedAnswerKeys() async throws(UserStoreError) -> [String] {
        try await read { database in
            try String.fetchAll(database, sql: "SELECT key FROM saved_answer ORDER BY key")
        }
    }

    /// Deletes the saved answers under some search keys (REQ-SAVE-3).
    ///
    /// - Parameter keys: The keys.
    /// - Throws: `UserStoreError.database`.
    public func deleteSavedAnswers(keys: [String]) async throws(UserStoreError) {
        guard !keys.isEmpty else {
            return
        }
        try await write { database in
            for key in keys {
                try database.execute(
                    sql: "DELETE FROM saved_answer WHERE key = ?", arguments: [key])
            }
        }
    }
}
