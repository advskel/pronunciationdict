import Foundation
import PronounceFallback
import PronounceKit
import PronounceStore
import Testing

@testable import PronounceFlow

/// Tests of what the phone's own data deletes, and when (`04` §5, REQ-UI-7, REQ-UI-17,
/// REQ-UI-18, REQ-PRIV-5), below the screen (D-59).
@MainActor
@Suite(.timeLimit(.minutes(1)))
internal struct UserDataDeletionTests {
    /// A fixed time, December 18, 2026, 14:03:22 UTC.
    nonisolated private static let start = Date(timeIntervalSince1970: 1_797_602_602)

    /// A store with two recent searches, one favorite, and one saved answer.
    ///
    /// - Parameter url: The store's file.
    /// - Returns: The store.
    /// - Throws: An error if the store cannot be written.
    private static func filledStore(at url: URL) async throws -> UserStore {
        let store = try GuessScreen.store(at: url)
        try await store.addRecentSearch("Peabody", key: "peabody", at: start)
        try await store.addRecentSearch("lead", key: "lead", at: start)
        try await store.addFavorite(
            NewFavorite(
                spelling: "Peabody",
                kind: .place,
                context: "Peabody, Massachusetts",
                sound: "",
                entries: "[]",
                date: start
            ))
        try await store.saveAnswer(
            key: "blorf", query: "blorf", records: "[]", engines: "", at: start)
        return store
    }

    /// Data on a file, not started.
    ///
    /// - Parameter url: The file.
    /// - Returns: The data.
    private static func data(at url: URL) -> UserData {
        UserData(clock: WallClock { start }) { UserStore.open(url: url) }
    }

    @Test
    internal func `REQ-UI-18 Clear History before the store has opened deletes the history`()
        async throws
    {
        let url = GuessScreen.newFile()
        defer { GuessScreen.remove(url) }
        let store = try await Self.filledStore(at: url)
        // R3-4: nothing has started the data yet, as when Settings opens while the dictionary
        // does.
        let data = Self.data(at: url)
        await data.clearHistory()
        #expect(data.recentSearches.isEmpty)
        #expect(try await store.recentSearches().isEmpty)
        #expect(try await store.savedAnswerKeys().isEmpty)
        await data.start()
        #expect(data.recentSearches.isEmpty)
        // REQ-UI-18: favorites are kept.
        #expect(data.favorites.map(\.key.spelling) == ["Peabody"])
    }

    @Test
    internal func `REQ-UI-7 Clear and Delete before the store has opened delete the searches`()
        async throws
    {
        let url = GuessScreen.newFile()
        defer { GuessScreen.remove(url) }
        let store = try await Self.filledStore(at: url)
        let deleting = Self.data(at: url)
        await deleting.delete(RecentSearch(key: "lead", query: "lead", usedAt: ""))
        #expect(try await store.recentSearches().map(\.query) == ["Peabody"])
        #expect(deleting.recentSearches.map(\.query) == ["Peabody"])
        let clearing = Self.data(at: url)
        await clearing.clearRecentSearches()
        #expect(try await store.recentSearches().isEmpty)
        #expect(clearing.recentSearches.isEmpty)
    }

    @Test
    internal func `REQ-UI-17 Remove before the store has opened removes the favorite`()
        async throws
    {
        let url = GuessScreen.newFile()
        defer { GuessScreen.remove(url) }
        let store = try await Self.filledStore(at: url)
        let data = Self.data(at: url)
        let key = FavoriteKey(
            spelling: "Peabody", kind: .place, context: "Peabody, Massachusetts", sound: "")
        await data.remove(FavoriteItem(key: key, card: nil))
        #expect(try await store.favorites().isEmpty)
        #expect(data.favorites.isEmpty)
    }

    @Test
    internal func `REQ-PRIV-5 Clear History deletes the recent searches and the saved answers`()
        async throws
    {
        let url = GuessScreen.newFile()
        defer { GuessScreen.remove(url) }
        let store = try await Self.filledStore(at: url)
        let data = Self.data(at: url)
        await data.start()
        await data.clearHistory()
        // R3-27: both lists, not only the one on screen.
        #expect(try await store.recentSearches().isEmpty)
        #expect(try await store.savedAnswerKeys().isEmpty)
        #expect(try await store.favorites().count == 1)
    }

    @Test
    internal func `REQ-UI-7 Clear on the list deletes the recent searches only`() async throws {
        let url = GuessScreen.newFile()
        defer { GuessScreen.remove(url) }
        let store = try await Self.filledStore(at: url)
        let data = Self.data(at: url)
        await data.start()
        await data.clearRecentSearches()
        #expect(try await store.recentSearches().isEmpty)
        // R3-27: the saved answers and the favorites stay.
        #expect(try await store.savedAnswerKeys() == ["blorf"])
        #expect(try await store.favorites().count == 1)
    }

    @Test
    internal func `REQ-UI-3 the store is opened once, however often the data is started`()
        async throws
    {
        let url = GuessScreen.newFile()
        defer { GuessScreen.remove(url) }
        _ = try await Self.filledStore(at: url)
        let openings = ChangeCount()
        let data = UserData(clock: WallClock { Self.start }) {
            openings.add()
            return UserStore.open(url: url)
        }
        // R3-27: two starts at once, then one more, then calls that start the data themselves.
        async let first: Void = data.start()
        async let second: Void = data.start()
        _ = await (first, second)
        await data.start()
        await data.clearRecentSearches()
        _ = await data.guesses(asking: Fallback(engines: []))
        #expect(openings.count == 1)
        #expect(data.favorites.count == 1)
    }
}
