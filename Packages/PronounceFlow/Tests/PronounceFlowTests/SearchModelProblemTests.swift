import Foundation
import PronounceKit
import PronounceStore
import Testing

@testable import PronounceFlow

/// Tests of the phone's own data and the field while the dictionary cannot be used (`06` §4,
/// REQ-DB-3, REQ-UI-17, REQ-UI-18), below the screen (D-59).
@MainActor
@Suite(.timeLimit(.minutes(1)))
internal struct SearchModelProblemTests {
    /// A fixed time, December 18, 2026, 14:03:22 UTC.
    nonisolated private static let start = Date(timeIntervalSince1970: 1_797_602_602)

    /// A store with one recent search, one favorite, and one saved answer.
    ///
    /// - Parameter url: The store's file.
    /// - Returns: The store.
    /// - Throws: An error if the store cannot be written.
    private static func filledStore(at url: URL) async throws -> UserStore {
        let store = try GuessScreen.store(at: url)
        try await store.addRecentSearch("Peabody", key: "peabody", at: start)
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

    @Test(arguments: [DictionaryProblem.missingOrDamaged, DictionaryProblem.tooNew])
    internal func `REQ-UI-17 with a dictionary problem, Favorites and Clear History still work`(
        problem: DictionaryProblem
    ) async throws {
        let url = GuessScreen.newFile()
        defer { GuessScreen.remove(url) }
        let store = try await Self.filledStore(at: url)
        let data = UserData { UserStore.open(url: url) }
        let model = SearchModel(userData: data, clock: FlowClock(ManualClock())) {
            .failure(problem)
        }
        await model.start()
        #expect(model.content == .problem(problem))
        // R3-4: the phone's own data needs no dictionary.
        #expect(data.favorites.map(\.key.spelling) == ["Peabody"])
        #expect(data.recentSearches.map(\.query) == ["Peabody"])
        await data.clearHistory()
        #expect(try await store.recentSearches().isEmpty)
        #expect(try await store.savedAnswerKeys().isEmpty)
        let favorite = try #require(data.favorites.first)
        await data.remove(favorite)
        #expect(try await store.favorites().isEmpty)
    }

    @Test
    internal func `REQ-DB-3 a tapped favorite or recent search fills no field that takes no input`()
        async
    {
        // R3-4: Favorites lists its rows also with a dictionary problem, and a tapped row
        // must not fill the disabled field.
        let broken = SearchModel(clock: FlowClock(ManualClock())) { .failure(.missingOrDamaged) }
        await broken.start()
        let favorite = FavoriteItem(
            key: FavoriteKey(spelling: "Peabody", kind: .place, context: "", sound: ""), card: nil)
        await broken.submit(favorite: favorite)
        await broken.submit(recent: RecentSearch(key: "peabody", query: "Peabody", usedAt: ""))
        await broken.submit(suggestion: "Peabody")
        await broken.submit(didYouMean: "Peabody")
        #expect(broken.query.isEmpty)
        #expect(broken.content == .problem(.missingOrDamaged))
        // The same while the dictionary is still opening.
        let opening = SearchModel(clock: FlowClock(ManualClock())) { nil }
        await opening.submit(favorite: favorite)
        #expect(opening.query.isEmpty)
        #expect(opening.content == .opening)
    }
}
