import Foundation
import GRDB
import Testing

@testable import PronounceStore

/// Tests of recent searches written together, for a query whose model answer came late
/// (D-276).
extension UserStoreTests {
    @Test
    internal func `D-276 a late query goes first and the later searches follow in their order`()
        async throws
    {
        let store = try Self.store()
        try await store.addRecentSearch("Koch", key: "koch", at: Self.start)
        try await store.addRecentSearch("worc", key: "worc", at: Self.start.addingTimeInterval(2))
        try await store.addRecentSearch("ant", key: "ant", at: Self.start.addingTimeInterval(3))
        try await store.addRecentSearches([
            NewRecentSearch(query: "Zoëlla", key: "zoella", date: Self.start.addingTimeInterval(1)),
            NewRecentSearch(query: "worc", key: "worc", date: Self.start.addingTimeInterval(2)),
            NewRecentSearch(query: "ant", key: "ant", date: Self.start.addingTimeInterval(3)),
        ])
        let kept = try await store.recentSearches()
        #expect(kept.map(\.query) == ["ant", "worc", "Zoëlla", "Koch"])
        #expect(kept.map(\.usedAt).sorted() == kept.map(\.usedAt).reversed())
    }

    @Test
    internal func `D-276 searches written together are written all or none`() async throws {
        let store = try Self.store()
        try await store.addRecentSearch("worc", key: "worc", at: Self.start.addingTimeInterval(2))
        try await store.addRecentSearch("ant", key: "ant", at: Self.start.addingTimeInterval(3))
        let before = try await store.recentSearches()
        // Another connection makes the last write of the batch fail.
        let other = try DatabaseQueue(path: Self.url.path)
        try await other.write { database in
            try database.execute(
                sql: """
                    CREATE TRIGGER refuse BEFORE INSERT ON recent WHEN NEW.key = 'ant'
                    BEGIN SELECT RAISE(ABORT, 'refused'); END
                    """)
        }
        try other.close()
        await #expect(throws: UserStoreError.self) {
            try await store.addRecentSearches([
                NewRecentSearch(query: "Zoëlla", key: "zoella", date: Self.start),
                NewRecentSearch(query: "worc", key: "worc", date: Self.start.addingTimeInterval(2)),
                NewRecentSearch(query: "ant", key: "ant", date: Self.start.addingTimeInterval(3)),
            ])
        }
        #expect(try await store.recentSearches() == before)
    }
}
