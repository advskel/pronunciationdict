import Foundation
import Testing

@testable import PronounceStore

/// Tests of a damaged file found on opening or on a later read or write, of times that never
/// repeat, and of deleted text that does not stay in the file (R3-1, R3-3, R3-6).
extension UserStoreTests {
    /// The offset of the first page overwritten, and the number of pages, as R3-3 showed it.
    private static let damagedPages = (offset: 12_288, count: 3)

    /// SQLite's page size for a new file.
    private static let pageSize = 4_096

    /// The byte written over the damaged pages.
    private static let damageByte: UInt8 = 0xAB

    /// The offset of the file change counter in SQLite's header, a number of four bytes that a
    /// writer bumps so that other connections drop their cached pages.
    private static let changeCounter = (offset: 24, length: 4)

    /// How many recent searches are written before the file is damaged.
    private static let filledSearches = 400

    /// The seconds since 1970 the clock is stuck at in R3-1's case, 14:03:22.402.
    private static let stuckSeconds = 1_797_602_602.402

    /// The time the clock is stuck at in R3-1's case.
    private static var stuckClock: Date {
        Date(timeIntervalSince1970: stuckSeconds)
    }

    /// The file set aside first.
    private static var firstAside: URL {
        url.deletingLastPathComponent().appendingPathComponent("user-damaged.sqlite")
    }

    /// Overwrites three pages of the test's file with 0xAB, and bumps the header's change counter
    /// so that an open connection reads them again.
    ///
    /// - Throws: An error when the file cannot be written.
    private static func damagePages() throws {
        let handle = try FileHandle(forUpdating: url)
        defer {
            try? handle.close()
        }
        try handle.seek(toOffset: UInt64(damagedPages.offset))
        try handle.write(
            contentsOf: Data(repeating: damageByte, count: damagedPages.count * pageSize))
        try handle.seek(toOffset: UInt64(changeCounter.offset))
        var bumped = Array(try #require(try handle.read(upToCount: changeCounter.length)))
        bumped[changeCounter.length - 1] &+= 1
        try handle.seek(toOffset: UInt64(changeCounter.offset))
        try handle.write(contentsOf: Data(bumped))
    }

    /// Writes 400 recent searches, so that the file has pages to damage.
    ///
    /// - Parameter store: The store.
    /// - Throws: `UserStoreError`.
    private static func fill(_ store: UserStore) async throws {
        for index in 0..<filledSearches {
            try await store.addRecentSearch(
                "query number \(index) with some length",
                key: "query number \(index) with some length",
                at: start.addingTimeInterval(Double(index)))
        }
    }

    @Test
    internal func `REQ-USR-7 a file damaged in a table is set aside on opening (R3-3)`()
        async throws
    {
        do {
            try await Self.fill(try Self.store())
        }
        try Self.damagePages()
        let damaged = try Data(contentsOf: Self.url)
        let store = try Self.store()
        #expect(try Data(contentsOf: Self.firstAside) == damaged)
        try await store.addRecentSearch("Peabody", key: "peabody", at: Self.start)
        #expect(try await store.recentSearches().map(\.query) == ["Peabody"])
    }

    @Test
    internal func `REQ-USR-7 a file found damaged on a later read is set aside (R3-3, D-276)`()
        async throws
    {
        let store = try Self.store()
        try await Self.fill(store)
        try Self.damagePages()
        #expect(try await store.recentSearches().isEmpty)
        #expect(FileManager.default.fileExists(atPath: Self.firstAside.path))
        try await store.addRecentSearch("Peabody", key: "peabody", at: Self.start)
        #expect(try await store.recentSearches().map(\.query) == ["Peabody"])
        #expect(try await UserStore.open(url: Self.url)?.recentSearches().count == 1)
    }

    @Test
    internal func `REQ-USR-7 a file found damaged on a later write is set aside (R3-3, D-276)`()
        async throws
    {
        let store = try Self.store()
        try await Self.fill(store)
        try Self.damagePages()
        try await store.addRecentSearch("Peabody", key: "peabody", at: Self.start)
        #expect(FileManager.default.fileExists(atPath: Self.firstAside.path))
        #expect(try await store.recentSearches().map(\.query) == ["Peabody"])
    }

    @Test
    internal func `REQ-PRIV-5 Clear History leaves no deleted text in the file (R3-6, D-276)`()
        async throws
    {
        let store = try Self.store()
        for index in 0..<50 {
            try await store.addRecentSearch(
                "zqxrecent\(index)", key: "zqxrecent\(index)", at: Self.start)
        }
        for index in 0..<200 {
            try await store.saveAnswer(
                key: "zqxsaved\(index)",
                query: "zqxsaved\(index)",
                records: "zqxrecords\(index)",
                engines: "bart",
                at: Self.start
            )
        }
        try await store.clearHistory()
        let bytes = try Data(contentsOf: Self.url)
        for marker in ["zqxrecent", "zqxsaved", "zqxrecords"] {
            #expect(!bytes.contains(Data(marker.utf8)), "\(marker) is still in the file")
        }
    }

    @Test
    internal func `D-358 Clear History deletes every damaged copy of the file`() async throws {
        let store = try Self.store()
        try await store.addRecentSearch("Peabody", key: "peabody", at: Self.start)
        let folder = Self.url.deletingLastPathComponent()
        let copies = [
            "user-damaged.sqlite", "user-damaged.sqlite-journal", "user-damaged-2.sqlite",
            "user-damaged-2.sqlite-wal", "user-damaged-12.sqlite-shm",
        ]
        let others = [
            "user-damaged-x.sqlite", "user-damaged.sqlite.txt", "other-damaged.sqlite",
            "user-damaged-.sqlite", "notes.txt",
        ]
        for name in copies + others {
            try Data("zqxsearch".utf8).write(to: folder.appendingPathComponent(name))
        }
        try await store.clearHistory()
        let left = try FileManager.default.contentsOfDirectory(atPath: folder.path)
        for name in copies {
            #expect(!left.contains(name), "\(name) is still there")
        }
        for name in others + ["user.sqlite"] {
            #expect(left.contains(name), "\(name) was deleted")
        }
        #expect(try await store.recentSearches().isEmpty)
    }

    @Test
    internal func `REQ-USR-1 a clock stuck in the past still gives a newer time each write (R3-1)`()
        async throws
    {
        for newest in ["2026-12-18T14:03:22.004Z", "2026-12-18T14:03:22.402Z"] {
            var previous = newest
            for _ in 0..<1_000 {
                let next = UserTime.text(of: Self.start.addingTimeInterval(-60), after: previous)
                guard next > previous else {
                    Issue.record("\(next) is not after \(previous)")
                    break
                }
                previous = next
            }
        }
        let store = try Self.store()
        for index in 0..<6 {
            try await store.addRecentSearch("q\(index)", key: "q\(index)", at: Self.stuckClock)
        }
        let kept = try await store.recentSearches()
        #expect(kept.map(\.query) == ["q5", "q4", "q3", "q2", "q1", "q0"])
        #expect(Set(kept.map(\.usedAt)).count == kept.count)
    }
}
