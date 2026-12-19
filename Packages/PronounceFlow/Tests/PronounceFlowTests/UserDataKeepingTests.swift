import PronounceStore
import Testing

@testable import PronounceFlow

/// Tests of how the phone's own data keeps a submitted query whose result came late
/// (`04` §5, REQ-USR-1, REQ-USR-4, D-276), below the screen (D-59).
@MainActor
@Suite(.timeLimit(.minutes(1)))
internal struct UserDataKeepingTests {
    /// How many reads of the store a test makes, at most, to see a change under way.
    private static let reads = 1_000

    /// Data on a store, started, with a time of day that moves on one second at each read.
    ///
    /// - Parameter store: The store, which the test reads too.
    /// - Returns: The data.
    private static func data(on store: UserStore) async -> UserData {
        let time = TickingTime()
        let data = UserData(clock: WallClock { time.next() }) { store }
        await data.start()
        return data
    }

    @Test
    internal func `D-276 an earlier submission of a search does not replace a later one`()
        async throws
    {
        let url = GuessScreen.newFile()
        defer { GuessScreen.remove(url) }
        let data = await Self.data(on: try GuessScreen.store(at: url))
        let earlier = data.submission()
        let later = data.submission()
        await data.remember("Blorf", submitted: later)
        // The same search's earlier submission, answered late, changes neither text nor time.
        await data.remember("blorf", submitted: earlier)
        #expect(data.recentSearches.map(\.query) == ["Blorf"])
        #expect(data.recentSearches.map(\.usedAt) == ["2026-12-18T14:03:24.000Z"])
    }

    @Test
    internal func `D-276 a late query brings back no search deleted or cleared since`()
        async throws
    {
        let url = GuessScreen.newFile()
        defer { GuessScreen.remove(url) }
        let store = try GuessScreen.store(at: url)
        let data = await Self.data(on: store)
        let first = data.submission()
        await data.remember("lead", submitted: data.submission())
        await data.remember("Peabody", submitted: data.submission())
        let deleted = try #require(data.recentSearches.first { $0.query == "lead" })
        await data.delete(deleted)
        // The late query goes below the searches kept after it: the deleted one is not one.
        await data.remember("blorf", submitted: first)
        #expect(data.recentSearches.map(\.query) == ["Peabody", "blorf"])
        let second = data.submission()
        await data.remember("Worcester", submitted: data.submission())
        await data.clearRecentSearches()
        await data.remember("zxqvort", submitted: second)
        let cleared: Set = ["lead", "Peabody", "blorf", "Worcester"]
        #expect(cleared.isDisjoint(with: data.recentSearches.map(\.query)))
        #expect(cleared.isDisjoint(with: try await store.recentSearches().map(\.query)))
    }

    @Test
    internal func `D-276 a Clear asked for while a late query is kept brings no search back`()
        async throws
    {
        let url = GuessScreen.newFile()
        defer { GuessScreen.remove(url) }
        let store = try GuessScreen.store(at: url)
        let data = await Self.data(on: store)
        let late = data.submission()
        let words = ["ant", "bee", "cat", "dog", "eel", "fox", "gnu", "hen"]
        for word in words {
            await data.remember(word, submitted: data.submission())
        }
        #expect(data.recentSearches.count == words.count)
        // The late query's turn takes the later searches out and puts them back after it.
        let keeping = Task { await data.remember("late", submitted: late) }
        var rows = words.count
        for _ in 0..<Self.reads where rows == words.count {
            rows = try await store.recentSearches().count
        }
        #expect(rows != words.count)
        // The list's Clear, asked for in the middle of that, waits its turn: it runs last.
        await data.clearRecentSearches()
        await GuessScreen.finished(keeping)
        #expect(data.recentSearches.isEmpty)
        #expect(try await store.recentSearches().isEmpty)
    }
}
