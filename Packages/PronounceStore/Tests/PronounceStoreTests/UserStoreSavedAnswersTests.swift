import Foundation
import GRDB
import Testing

@testable import PronounceStore

/// Tests of the saved answers (REQ-USR-3, REQ-SAVE-1 to -3).
@Suite(.temporaryFolder)
internal struct UserStoreSavedAnswersTests {
    /// A fixed time, December 18, 2026, 14:03:22 UTC.
    private static let start = Date(timeIntervalSince1970: 1_797_602_602)

    /// The test's `user.sqlite`.
    private static var url: URL {
        (TemporaryFolder.current ?? FileManager.default.temporaryDirectory)
            .appendingPathComponent("Support/user.sqlite")
    }

    /// Opens the test's store.
    ///
    /// - Returns: The store.
    /// - Throws: An error when it cannot be opened.
    private static func store() throws -> UserStore {
        try #require(UserStore.open(url: url))
    }

    @Test
    internal func `REQ-USR-3 a saved answer is kept, replaced, and read back`() async throws {
        let store = try Self.store()
        #expect(try await store.savedAnswer(key: "blorf") == nil)
        try await store.saveAnswer(
            key: "blorf", query: "Blorf", records: "r1", engines: "a", at: Self.start)
        let first = try #require(try await store.savedAnswer(key: "blorf"))
        #expect(first.query == "Blorf")
        #expect(first.records == "r1")
        #expect(first.engines == "a")
        #expect(first.updatedAt == "2026-12-18T14:03:22.000Z")
        #expect(first.usedAt == first.updatedAt)
        try await store.saveAnswer(
            key: "blorf",
            query: "blorf",
            records: "r2",
            engines: "a,b",
            at: Self.start.addingTimeInterval(1)
        )
        let second = try #require(try await store.savedAnswer(key: "blorf"))
        #expect(second.records == "r2")
        #expect(second.engines == "a,b")
        #expect(try await store.savedAnswerKeys() == ["blorf"])
    }

    @Test
    internal func `P-FB-5 at most 5,000 saved answers, the least recently used removed first`()
        async throws
    {
        let store = try Self.store()
        let queue = try DatabaseQueue(path: Self.url.path)
        try await queue.write { database in
            for index in 0..<StoreConstants.savedAnswerLimit {
                let time = String(format: "2026-12-01T00:%02d:%02d.000Z", index / 60, index % 60)
                try database.execute(
                    sql: "INSERT INTO saved_answer VALUES (?, ?, '', '', ?, ?)",
                    arguments: ["k\(index)", "k\(index)", time, time])
            }
        }
        // D-262: showing the oldest answer again keeps it.
        try await store.markAnswerUsed(key: "k0", at: Self.start)
        try await store.saveAnswer(
            key: "new", query: "new", records: "", engines: "", at: Self.start)
        let keys = Set(try await store.savedAnswerKeys())
        #expect(keys.count == StoreConstants.savedAnswerLimit)
        #expect(keys.contains("new"))
        #expect(keys.contains("k0"))
        #expect(!keys.contains("k1"))
        #expect(keys.contains("k2"))
    }

    @Test
    internal func `D-262 an answer shown again is marked used`() async throws {
        let store = try Self.store()
        try await store.saveAnswer(key: "a", query: "a", records: "", engines: "", at: Self.start)
        try await store.markAnswerUsed(key: "a", at: Self.start.addingTimeInterval(60))
        let row = try #require(try await store.savedAnswer(key: "a"))
        #expect(row.usedAt == "2026-12-18T14:04:22.000Z")
        #expect(row.updatedAt == "2026-12-18T14:03:22.000Z")
    }

    @Test
    internal func `REQ-SAVE-3 saved answers are deleted by key`() async throws {
        let store = try Self.store()
        for key in ["a", "b", "c"] {
            try await store.saveAnswer(
                key: key, query: key, records: "", engines: "", at: Self.start)
        }
        try await store.deleteSavedAnswers(keys: ["a", "c", "zz"])
        try await store.deleteSavedAnswers(keys: [])
        #expect(try await store.savedAnswerKeys() == ["b"])
    }
}
