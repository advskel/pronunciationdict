import Foundation
import GRDB
import PronounceKit
import Testing

@testable import PronounceStore

/// Tests of the phone's own data (`04` §5, REQ-USR-1 to -7).
@Suite(.temporaryFolder)
internal struct UserStoreTests {
    /// A fixed time, December 18, 2026, 14:03:22 UTC.
    internal static let start = Date(timeIntervalSince1970: 1_797_602_602)

    /// The test's `user.sqlite`.
    internal static var url: URL {
        (TemporaryFolder.current ?? FileManager.default.temporaryDirectory)
            .appendingPathComponent("Support/user.sqlite")
    }

    /// Opens the test's store.
    ///
    /// - Returns: The store.
    /// - Throws: An error when it cannot be opened.
    internal static func store() throws -> UserStore {
        try #require(UserStore.open(url: url))
    }

    /// Adds recent searches named q0, q1, and so on, one second apart.
    ///
    /// - Parameters:
    ///   - count: How many.
    ///   - store: The store.
    /// - Throws: `UserStoreError`.
    private static func addSearches(_ count: Int, to store: UserStore) async throws {
        for index in 0..<count {
            try await store.addRecentSearch(
                "q\(index)", key: "q\(index)", at: start.addingTimeInterval(Double(index)))
        }
    }

    @Test(arguments: [49, 50, 51])
    internal func `P-SRCH-8 at most 50 recent searches are kept, the newest`(count: Int)
        async throws
    {
        let store = try Self.store()
        try await Self.addSearches(count, to: store)
        let kept = try await store.recentSearches()
        #expect(kept.count == min(count, StoreConstants.recentSearchLimit))
        #expect(kept.first?.query == "q\(count - 1)")
        #expect(kept.last?.query == (count > StoreConstants.recentSearchLimit ? "q1" : "q0"))
    }

    @Test
    internal func `REQ-USR-1 a repeated search moves to the top with its newer text`() async throws
    {
        let store = try Self.store()
        try await store.addRecentSearch("Peabody", key: "peabody", at: Self.start)
        try await store.addRecentSearch("Koch", key: "koch", at: Self.start.addingTimeInterval(1))
        try await store.addRecentSearch(
            "peabody", key: "peabody", at: Self.start.addingTimeInterval(2))
        let kept = try await store.recentSearches()
        #expect(kept.map(\.query) == ["peabody", "Koch"])
        #expect(kept.first?.usedAt == "2026-12-18T14:03:24.000Z")
    }

    @Test
    internal func `REQ-USR-1 a clock that went back still puts the newest first`() async throws {
        let store = try Self.store()
        try await store.addRecentSearch("Koch", key: "koch", at: Self.start)
        try await store.addRecentSearch("worc", key: "worc", at: Self.start.addingTimeInterval(-60))
        let kept = try await store.recentSearches()
        #expect(kept.map(\.query) == ["worc", "Koch"])
        #expect(kept.first?.usedAt == "2026-12-18T14:03:22.001Z")
    }

    @Test
    internal func `REQ-UI-7 one recent search or all of them are deleted`() async throws {
        let store = try Self.store()
        try await Self.addSearches(3, to: store)
        try await store.deleteRecentSearch(key: "q1")
        #expect(try await store.recentSearches().map(\.query) == ["q2", "q0"])
        try await store.clearRecentSearches()
        #expect(try await store.recentSearches().isEmpty)
    }

    @Test
    internal func `REQ-UI-18 Clear History empties recents and saved answers and keeps favorites`()
        async throws
    {
        let store = try Self.store()
        try await Self.addSearches(2, to: store)
        try await store.addFavorite(
            NewFavorite(
                spelling: "live",
                kind: .word,
                context: "",
                sound: "",
                entries: "[]",
                date: Self.start
            ))
        let queue = try DatabaseQueue(path: Self.url.path)
        try await queue.write { database in
            try database.execute(
                sql: "INSERT INTO saved_answer VALUES ('delulu', 'delulu', '', '', '', '')")
        }
        try await store.clearHistory()
        #expect(try await store.recentSearches().isEmpty)
        #expect(try await store.favorites().count == 1)
        let answers = try await queue.read { database in
            try Int.fetchOne(database, sql: "SELECT COUNT(*) FROM saved_answer")
        }
        #expect(answers == 0)
    }

    @Test
    internal func `REQ-USR-2 favorites are kept newest first and replaced, not repeated`()
        async throws
    {
        let store = try Self.store()
        try await store.addFavorite(
            NewFavorite(
                spelling: "live",
                kind: .word,
                context: "",
                sound: "",
                entries: "[1]",
                date: Self.start
            ))
        try await store.addFavorite(
            NewFavorite(
                spelling: "Peabody",
                kind: .place,
                context: "Peabody, Massachusetts",
                sound: "",
                entries: "[2]",
                date: Self.start.addingTimeInterval(1)
            ))
        try await store.addFavorite(
            NewFavorite(
                spelling: "live",
                kind: .word,
                context: "",
                sound: "",
                entries: "[3]",
                date: Self.start.addingTimeInterval(2)
            ))
        let favorites = try await store.favorites()
        #expect(favorites.map(\.entries) == ["[3]", "[2]"])
        #expect(favorites.last?.kind == .place)
        try await store.removeFavorite(
            spelling: "live", kind: .word, context: "", sound: "")
        #expect(try await store.favorites().map(\.spelling) == ["Peabody"])
    }

    @Test
    internal func `REQ-USR-1 the migration on an empty file and on an existing one`() async throws {
        do {
            let store = try Self.store()
            try await store.addRecentSearch("Koch", key: "koch", at: Self.start)
        }
        let reopened = try Self.store()
        #expect(try await reopened.recentSearches().map(\.query) == ["Koch"])
        let tables = try await DatabaseQueue(path: Self.url.path).read { database in
            try String.fetchAll(
                database, sql: "SELECT name FROM sqlite_master WHERE type = 'table' ORDER BY name")
        }
        #expect(tables == ["favorite", "grdb_migrations", "recent", "saved_answer"])
    }

    @Test
    internal func `REQ-USR-7 a damaged file is set aside, never deleted`() throws {
        let folder = Self.url.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let damaged =
            Data("not a database, but long enough to be read as one: ".utf8)
            + Data(repeating: 7, count: 4_096)
        try damaged.write(to: Self.url)
        _ = try Self.store()
        let firstAside = folder.appendingPathComponent("user-damaged.sqlite")
        #expect(try Data(contentsOf: firstAside) == damaged)
        try damaged.write(to: Self.url)
        _ = try Self.store()
        let secondAside = folder.appendingPathComponent("user-damaged-2.sqlite")
        #expect(try Data(contentsOf: secondAside) == damaged)
    }

    @Test
    internal func `REQ-USR-7 a newer version's file is left as it is`() async throws {
        do {
            _ = try Self.store()
        }
        let queue = try DatabaseQueue(path: Self.url.path)
        try await queue.write { database in
            try database.execute(sql: "INSERT INTO grdb_migrations VALUES ('3')")
        }
        #expect(UserStore.open(url: Self.url) == nil)
        let still = try await queue.read { database in
            try String.fetchAll(database, sql: "SELECT identifier FROM grdb_migrations")
        }
        #expect(still.sorted() == ["1", "2", "3"])
    }

    @Test
    internal func `REQ-USR-7 a file that cannot be opened gives no store`() throws {
        let folder = Self.url.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: Self.url, withIntermediateDirectories: true)
        #expect(UserStore.open(url: Self.url) == nil)
        #expect(FileManager.default.fileExists(atPath: folder.path))
    }

    @Test
    internal func `REQ-USR-4 times are ISO 8601 in UTC with milliseconds`() {
        #expect(UserTime.text(of: Self.start) == "2026-12-18T14:03:22.000Z")
        #expect(UserTime.text(of: Self.start, after: nil) == "2026-12-18T14:03:22.000Z")
        #expect(
            UserTime.text(of: Self.start, after: "2026-12-18T14:03:21.999Z")
                == "2026-12-18T14:03:22.000Z")
        #expect(UserTime.text(of: Self.start, after: "junk") == "2026-12-18T14:03:22.000Z")
    }

    @Test
    internal func `REQ-USR-2 a favorite of an unknown kind is left out and hides no other (D-397)`()
        async throws
    {
        let store = try Self.store()
        try await store.addFavorite(
            NewFavorite(
                spelling: "Pikachu",
                kind: .topic,
                context: "",
                sound: "",
                entries: "[]",
                date: Self.start
            ))
        try await DatabaseQueue(path: Self.url.path).write { database in
            try database.execute(
                sql: "INSERT INTO favorite VALUES (9, 'x', 'thing', '', '', '[]', 'now')")
        }
        // `topic`, which the dictionary no longer has, still reads.
        #expect(try await store.favorites().map(\.spelling) == ["Pikachu"])
        // The row stays in the file, for a version of the app that knows its kind.
        let kinds = try await DatabaseQueue(path: Self.url.path).read { database in
            try String.fetchAll(database, sql: "SELECT kind FROM favorite ORDER BY id")
        }
        #expect(kinds == ["topic", "thing"])
    }
}
