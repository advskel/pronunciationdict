import Foundation
import GRDB
import PronounceKit

/// The phone's own data, `user.sqlite`: recent searches, favorites, and saved answers (`04` §5).
///
/// Its schema changes only through numbered migrations. Opening is synchronous, so a caller opens
/// it off the main actor; each read and write after that runs off the main actor (REQ-ARCH-5).
public final class UserStore: Sendable {
    /// What came of one try to open the file.
    private enum Opening {
        /// The file is open and up to date.
        case opened(DatabaseQueue)

        /// SQLite reports the file damaged or not a database (D-255).
        case damaged

        /// Any other failure: the file is left as it is (D-255).
        case unavailable
    }

    /// The number a second damaged file set aside takes, after `user-damaged.sqlite`.
    private static let firstRepeatNumber = 2

    /// The files SQLite keeps beside a database, moved with it when it is set aside.
    private static let companionSuffixes = ["-journal", "-wal", "-shm"]

    /// The numbered migrations: the first creates the three tables of `04` §5.
    private static var migrator: DatabaseMigrator {
        var numbered = DatabaseMigrator()
        numbered.registerMigration(StoreConstants.firstUserMigration) { database in
            try database.execute(
                sql: """
                    CREATE TABLE recent (
                        key TEXT PRIMARY KEY, query TEXT NOT NULL, used_at TEXT NOT NULL
                    ) WITHOUT ROWID;
                    CREATE TABLE favorite (
                        id INTEGER PRIMARY KEY, spelling TEXT NOT NULL, kind TEXT NOT NULL,
                        context TEXT NOT NULL, entries TEXT NOT NULL, added_at TEXT NOT NULL,
                        UNIQUE (spelling, kind, context));
                    CREATE TABLE saved_answer (
                        key TEXT PRIMARY KEY, query TEXT NOT NULL, records TEXT NOT NULL,
                        engines TEXT NOT NULL, updated_at TEXT NOT NULL, used_at TEXT NOT NULL
                    ) WITHOUT ROWID;
                    """)
        }
        return numbered
    }

    /// The connection.
    private let queue: DatabaseQueue

    /// Wraps an open, migrated connection.
    ///
    /// - Parameter queue: The connection.
    private init(queue: DatabaseQueue) {
        self.queue = queue
    }

    /// Opens the file, creating it and its folder if needed, and brings its schema up to date
    /// (REQ-USR-1 to -4).
    ///
    /// A file SQLite reports damaged or not a database is renamed aside, never deleted, and an
    /// empty one is started; any other failure, such as a full disk or a file a newer version of
    /// the app has migrated, leaves the file as it is and gives nil (REQ-USR-7, D-255).
    ///
    /// - Parameter url: The file, such as `user.sqlite` in Application Support.
    /// - Returns: The store, or nil when the file cannot be used this time.
    public static func open(url: URL) -> UserStore? {
        try? FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        switch tryOpening(url) {
        case .opened(let queue):
            return UserStore(queue: queue)

        case .unavailable:
            return nil

        case .damaged:
            guard setAside(url) else {
                return nil
            }
            if case .opened(let queue) = tryOpening(url) {
                return UserStore(queue: queue)
            }
            return nil
        }
    }

    /// Opens and migrates the file once.
    ///
    /// - Parameter url: The file.
    /// - Returns: What came of it.
    private static func tryOpening(_ url: URL) -> Opening {
        do {
            let connection = try DatabaseQueue(path: url.path)
            let migrations = migrator
            // D-255: a newer version's file is left alone; migrating it would fail its checks.
            if try connection.read({ database in try migrations.hasBeenSuperseded(database) }) {
                return .unavailable
            }
            try migrations.migrate(connection)
            return .opened(connection)
        } catch let error as DatabaseError
            where error.resultCode == .SQLITE_NOTADB || error.resultCode == .SQLITE_CORRUPT
        {
            return .damaged
        } catch {
            return .unavailable
        }
    }

    /// Renames a damaged file aside, with the files SQLite keeps beside it, to the first free
    /// name of `user-damaged.sqlite`, `user-damaged-2.sqlite`, and so on (D-255).
    ///
    /// - Parameter url: The damaged file.
    /// - Returns: Whether the file was moved.
    private static func setAside(_ url: URL) -> Bool {
        let folder = url.deletingLastPathComponent()
        let base = url.deletingPathExtension().lastPathComponent + StoreConstants.damagedSuffix
        let pathExtension = url.pathExtension
        var number = 1
        var target = folder.appendingPathComponent(base).appendingPathExtension(pathExtension)
        while FileManager.default.fileExists(atPath: target.path) {
            number = max(number + 1, firstRepeatNumber)
            target = folder.appendingPathComponent("\(base)-\(number)")
                .appendingPathExtension(pathExtension)
        }
        do {
            try FileManager.default.moveItem(at: url, to: target)
        } catch {
            return false
        }
        for suffix in companionSuffixes {
            let companion = URL(fileURLWithPath: url.path + suffix)
            if FileManager.default.fileExists(atPath: companion.path) {
                try? FileManager.default.moveItem(
                    at: companion, to: URL(fileURLWithPath: target.path + suffix))
            }
        }
        return true
    }

    /// The recent searches, newest first (REQ-USR-1).
    ///
    /// - Returns: The rows.
    /// - Throws: `UserStoreError.database`.
    public func recentSearches() async throws(UserStoreError) -> [RecentSearch] {
        try await read { database in
            let rows = try Row.fetchAll(
                database, sql: "SELECT key, query, used_at FROM recent ORDER BY used_at DESC, key")
            return try rows.map { row in
                RecentSearch(
                    key: try row.decode(String.self, forColumn: "key"),
                    query: try row.decode(String.self, forColumn: "query"),
                    usedAt: try row.decode(String.self, forColumn: "used_at"))
            }
        }
    }

    /// Keeps a submitted query that gave a result: it replaces any row with its search key, goes
    /// to the top, and only the newest P-SRCH-8 are kept (REQ-USR-1, D-253).
    ///
    /// - Parameters:
    ///   - query: The query as typed.
    ///   - key: Its search key (REQ-KEY-1).
    ///   - date: When it was submitted.
    /// - Throws: `UserStoreError.database`.
    public func addRecentSearch(_ query: String, key: String, at date: Date)
        async throws(UserStoreError)
    {
        try await write { database in
            let newest = try String.fetchOne(database, sql: "SELECT MAX(used_at) FROM recent")
            try database.execute(
                sql: """
                    INSERT INTO recent (key, query, used_at) VALUES (?, ?, ?)
                    ON CONFLICT (key) DO UPDATE SET query = excluded.query,
                        used_at = excluded.used_at
                    """,
                arguments: [key, query, UserTime.text(of: date, after: newest)])
            try database.execute(
                sql: """
                    DELETE FROM recent WHERE key NOT IN
                        (SELECT key FROM recent ORDER BY used_at DESC, key LIMIT ?)
                    """,
                arguments: [StoreConstants.recentSearchLimit])
        }
    }

    /// Deletes one recent search (REQ-UI-7).
    ///
    /// - Parameter key: Its search key.
    /// - Throws: `UserStoreError.database`.
    public func deleteRecentSearch(key: String) async throws(UserStoreError) {
        try await write { database in
            try database.execute(sql: "DELETE FROM recent WHERE key = ?", arguments: [key])
        }
    }

    /// Deletes every recent search, without the saved answers (REQ-UI-7).
    ///
    /// - Throws: `UserStoreError.database`.
    public func clearRecentSearches() async throws(UserStoreError) {
        try await write { database in
            try database.execute(sql: "DELETE FROM recent")
        }
    }

    /// Deletes every recent search and every saved answer at once; favorites are kept
    /// (REQ-UI-18, REQ-PRIV-5).
    ///
    /// - Throws: `UserStoreError.database`.
    public func clearHistory() async throws(UserStoreError) {
        try await write { database in
            try database.execute(sql: "DELETE FROM recent; DELETE FROM saved_answer")
        }
    }

    /// The favorites, newest first (REQ-UI-17).
    ///
    /// - Returns: The rows.
    /// - Throws: `UserStoreError.database`, also for a kind code that names nothing.
    public func favorites() async throws(UserStoreError) -> [StoredFavorite] {
        try await read { database in
            let rows = try Row.fetchAll(
                database,
                sql: """
                    SELECT spelling, kind, context, entries, added_at FROM favorite
                    ORDER BY added_at DESC, id DESC
                    """)
            return try rows.map { row in
                let code = try row.decode(String.self, forColumn: "kind")
                guard let kind = EntryKind(code: code) else {
                    throw UserStoreError.database("favorite.kind: \(code)")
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
            let newest = try String.fetchOne(database, sql: "SELECT MAX(added_at) FROM favorite")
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

    /// Runs one read off the main actor and gives its errors the store's type.
    ///
    /// - Parameter body: The read.
    /// - Returns: What the read returns.
    /// - Throws: `UserStoreError.database`.
    internal func read<Value: Sendable>(_ body: @escaping @Sendable (Database) throws -> Value)
        async throws(UserStoreError) -> Value
    {
        do {
            return try await queue.read(body)
        } catch let error as UserStoreError {
            throw error
        } catch {
            throw .database(String(describing: error))
        }
    }

    /// Runs one write, in a transaction, off the main actor and gives its errors the store's type.
    ///
    /// - Parameter body: The write.
    /// - Throws: `UserStoreError.database`.
    internal func write(_ body: @escaping @Sendable (Database) throws -> Void)
        async throws(UserStoreError)
    {
        do {
            try await queue.write(body)
        } catch {
            throw .database(String(describing: error))
        }
    }

    /// Closes the connection when the last reference goes.
    deinit {
        // GRDB closes the connection itself.
    }
}
