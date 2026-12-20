import Foundation
import GRDB
import Synchronization

/// The phone's own data, `user.sqlite`: recent searches, favorites, and saved answers (`04` §5).
///
/// Its schema changes only through numbered migrations. Opening is synchronous, so a caller opens
/// it off the main actor; each read and write after that runs off the main actor (REQ-ARCH-5).
///
/// A file SQLite reports damaged or not a database, on opening or on any later read or write, is
/// set aside and an empty one started; the read or write then runs on the new file, so no error
/// reaches the caller for it (REQ-USR-7, D-255, D-276).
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

    /// The result of `PRAGMA quick_check` on a sound file.
    private static let soundFile = "ok"

    /// The connection's settings: SQLite overwrites what is deleted, so that text the user
    /// deleted does not stay in the file's free pages (REQ-PRIV-5, D-276).
    private static var configuration: Configuration {
        var settings = Configuration()
        settings.prepareDatabase { database in
            try database.execute(sql: "PRAGMA secure_delete = ON")
        }
        return settings
    }

    /// The file.
    private let url: URL

    /// The connection, replaced when the file is found damaged after opening (D-276).
    private let connection: Mutex<DatabaseQueue>

    /// Wraps an open, migrated connection.
    ///
    /// - Parameters:
    ///   - url: The file.
    ///   - queue: The connection.
    private init(url: URL, queue: DatabaseQueue) {
        self.url = url
        self.connection = Mutex(queue)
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
        guard let queue = openOrStartAgain(url) else {
            return nil
        }
        return UserStore(url: url, queue: queue)
    }

    /// Opens the file, or sets it aside and starts an empty one when SQLite reports it damaged
    /// (REQ-USR-7, D-255).
    ///
    /// - Parameter url: The file.
    /// - Returns: The connection, or nil when the file cannot be used this time.
    private static func openOrStartAgain(_ url: URL) -> DatabaseQueue? {
        switch tryOpening(url) {
        case .opened(let queue):
            return queue

        case .unavailable:
            return nil

        case .damaged:
            guard setAside(url), case .opened(let queue) = tryOpening(url) else {
                return nil
            }
            return queue
        }
    }

    /// Opens, checks, and migrates the file once.
    ///
    /// The check reads every page, so that damage in any table is seen on opening and not only
    /// on a later read (D-276).
    ///
    /// - Parameter url: The file.
    /// - Returns: What came of it.
    private static func tryOpening(_ url: URL) -> Opening {
        let queue: DatabaseQueue
        do {
            queue = try DatabaseQueue(path: url.path, configuration: configuration)
        } catch {
            return isDamage(error) ? .damaged : .unavailable
        }
        do {
            let migrations = migrator
            let (check, superseded) = try queue.read { database in
                (
                    try String.fetchAll(database, sql: "PRAGMA quick_check"),
                    try migrations.hasBeenSuperseded(database)
                )
            }
            guard check == [soundFile] else {
                try? queue.close()
                return .damaged
            }
            // D-255: a newer version's file is left alone; migrating it would fail its checks.
            if superseded {
                try? queue.close()
                return .unavailable
            }
            try migrations.migrate(queue)
            return .opened(queue)
        } catch {
            try? queue.close()
            return isDamage(error) ? .damaged : .unavailable
        }
    }

    /// Whether SQLite reports the file damaged or not a database (REQ-USR-7).
    ///
    /// - Parameter error: The error.
    /// - Returns: True for SQLITE_CORRUPT and SQLITE_NOTADB.
    private static func isDamage(_ error: any Error) -> Bool {
        guard let failure = error as? DatabaseError else {
            return false
        }
        return failure.resultCode == .SQLITE_NOTADB || failure.resultCode == .SQLITE_CORRUPT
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

    /// Deletes every damaged copy of a file that `setAside` made: `user-damaged.sqlite`,
    /// `user-damaged-2.sqlite`, and so on, each with its companion files (D-358).
    ///
    /// A copy that cannot be deleted is left, without a message, as other failures of the file
    /// are (D-255).
    ///
    /// - Parameter url: The file whose copies they are.
    private static func deleteDamagedCopies(of url: URL) {
        let folder = url.deletingLastPathComponent()
        let base = url.deletingPathExtension().lastPathComponent + StoreConstants.damagedSuffix
        let pathExtension = "." + url.pathExtension
        let names = (try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []
        for name in names where isDamagedCopy(name, base: base, pathExtension: pathExtension) {
            try? FileManager.default.removeItem(at: folder.appendingPathComponent(name))
        }
    }

    /// Whether a file's name is one `setAside` gives a damaged copy or its companion file.
    ///
    /// - Parameters:
    ///   - name: The file's name.
    ///   - base: The copies' base name, such as `user-damaged`.
    ///   - pathExtension: The copies' extension with its dot, such as `.sqlite`.
    /// - Returns: True for `user-damaged.sqlite`, `user-damaged-2.sqlite-wal`, and the like.
    private static func isDamagedCopy(_ name: String, base: String, pathExtension: String) -> Bool {
        guard name.hasPrefix(base) else {
            return false
        }
        var rest = name.dropFirst(base.count)
        if rest.hasPrefix("-") {
            let digits = rest.dropFirst().prefix { $0.isASCII && $0.isNumber }
            guard !digits.isEmpty else {
                return false
            }
            rest = rest.dropFirst(1 + digits.count)
        }
        guard rest.hasPrefix(pathExtension) else {
            return false
        }
        let suffix = String(rest.dropFirst(pathExtension.count))
        return suffix.isEmpty || companionSuffixes.contains(suffix)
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
            try Self.keep(query, key: key, at: date, in: database)
            try Self.trimRecentSearches(in: database)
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
    /// It also deletes every damaged copy of the file set aside, with the files SQLite kept
    /// beside it, so that no search or saved answer stays on the phone in one (D-358).
    ///
    /// - Throws: `UserStoreError.database`.
    public func clearHistory() async throws(UserStoreError) {
        Self.deleteDamagedCopies(of: url)
        try await write { database in
            try database.execute(sql: "DELETE FROM recent; DELETE FROM saved_answer")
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
        try await run { queue in try await queue.read(body) }
    }

    /// Runs one write, in a transaction, off the main actor and gives its errors the store's type.
    ///
    /// - Parameter body: The write.
    /// - Throws: `UserStoreError.database`.
    internal func write(_ body: @escaping @Sendable (Database) throws -> Void)
        async throws(UserStoreError)
    {
        try await run { queue in try await queue.write(body) }
    }

    /// Runs one read or write on the connection; when SQLite reports the file damaged, sets it
    /// aside, starts an empty one, and runs it once more there (REQ-USR-7, D-276).
    ///
    /// - Parameter operation: The read or write.
    /// - Returns: What it returns.
    /// - Throws: `UserStoreError.database`.
    private func run<Value: Sendable>(
        _ operation: @Sendable (DatabaseQueue) async throws -> Value
    ) async throws(UserStoreError) -> Value {
        let used = connection.withLock { $0 }
        do {
            return try await operation(used)
        } catch let error as UserStoreError {
            throw error
        } catch {
            guard Self.isDamage(error), let fresh = startAgain(after: used) else {
                throw .database(String(describing: error))
            }
            do {
                return try await operation(fresh)
            } catch let error as UserStoreError {
                throw error
            } catch {
                throw .database(String(describing: error))
            }
        }
    }

    /// Sets the damaged file aside and opens an empty one in its place, once for each damaged
    /// connection, however many reads and writes found it (REQ-USR-7, D-276).
    ///
    /// - Parameter used: The connection that found the damage.
    /// - Returns: The connection to use now, or nil when no new file could be started.
    private func startAgain(after used: DatabaseQueue) -> DatabaseQueue? {
        connection.withLock { current in
            guard current === used else {
                return current
            }
            try? used.close()
            guard Self.setAside(url), case .opened(let fresh) = Self.tryOpening(url) else {
                return nil
            }
            current = fresh
            return fresh
        }
    }

    /// Closes the connection when the last reference goes.
    deinit {
        // GRDB closes the connection itself.
    }
}
