import Foundation
import PronounceKit
import PronounceStore
import Testing

@testable import PronounceFlow

/// Tests of recent searches and favorites below the screen (`04` §5, `06` §2, §3, §8, D-59).
@MainActor
@Suite(.timeLimit(.minutes(1)))
internal struct UserDataTests {
    /// A fixed time, December 18, 2026, 14:03:22 UTC.
    nonisolated private static let start = Date(timeIntervalSince1970: 1_797_602_602)

    /// A new, empty folder for one test's `user.sqlite`.
    ///
    /// - Returns: The file's place in it.
    private static func newFile() -> URL {
        FileManager.default.temporaryDirectory
            .appendingPathComponent("PronounceFlowTests-\(UUID().uuidString)")
            .appendingPathComponent("user.sqlite")
    }

    /// Deletes a test's folder.
    ///
    /// - Parameter url: The file whose folder goes.
    private static func remove(_ url: URL) {
        try? FileManager.default.removeItem(at: url.deletingLastPathComponent())
    }

    /// Data on a file, with a clock that stands still: each new time is still the newest, one
    /// millisecond on (REQ-USR-1).
    ///
    /// - Parameter url: The file.
    /// - Returns: The data, started.
    private static func data(at url: URL) async -> UserData {
        let data = UserData(clock: WallClock { start }) { UserStore.open(url: url) }
        await data.start()
        return data
    }

    /// A model on the fixture dictionary that keeps its searches in data, started.
    ///
    /// - Parameter data: The data.
    /// - Returns: The model.
    private static func started(with data: UserData) async -> SearchModel {
        let model = SearchModel(userData: data, clock: FlowClock(ManualClock())) {
            await OpenedDictionary.open(url: FixtureDictionary.url)
        }
        await model.start()
        return model
    }

    /// The cards a model shows, corrected or not.
    ///
    /// - Parameter model: The model.
    /// - Returns: The cards.
    private static func cards(_ model: SearchModel) -> [EntryCard] {
        switch model.content {
        case .cards(let cards, _), .corrected(_, let cards):
            cards

        default:
            []
        }
    }

    @Test
    internal func `REQ-UITEST-4 add a favorite, relaunch, and find it in Favorites`() async throws {
        let url = Self.newFile()
        defer { Self.remove(url) }
        do {
            let model = await Self.started(with: await Self.data(at: url))
            model.query = "Peabody"
            await model.submit()
            let place = try #require(Self.cards(model).first { $0.kinds == [.place] })
            await model.userData.toggleFavorite(place)
            #expect(model.userData.isFavorite(place))
        }
        let relaunched = await Self.started(with: await Self.data(at: url))
        let favorite = try #require(relaunched.userData.favorites.first)
        #expect(relaunched.userData.favorites.count == 1)
        #expect(favorite.key.spelling == "Peabody")
        #expect(favorite.card?.context == "Peabody, Massachusetts")
        #expect(favorite.card?.pronunciations.first?.respelling == "PEE-buh-dee")
        #expect(relaunched.userData.recentSearches.map(\.query) == ["Peabody"])
        #expect(relaunched.showsRecentSearches)
        #expect(!relaunched.showsHint)
        await relaunched.submit(favorite: favorite)
        #expect(Self.cards(relaunched).contains { $0.spelling == "Peabody" })
    }

    @Test
    internal func `D-253 a search is kept as typed only when it gave a result`() async throws {
        let url = Self.newFile()
        defer { Self.remove(url) }
        let model = await Self.started(with: await Self.data(at: url))
        model.query = "qqqqzzzz"
        await model.submit()
        #expect(model.content == .nothingFound(didYouMean: []))
        #expect(model.userData.recentSearches.isEmpty)
        #expect(model.showsHint == false)
        model.query = "worcseter"
        await model.submit()
        model.query = "PEABODY"
        await model.submit()
        model.query = "Peabody"
        await model.submit()
        #expect(model.userData.recentSearches.map(\.query) == ["Peabody", "worcseter"])
        let recent = try #require(model.userData.recentSearches.last)
        await model.submit(recent: recent)
        #expect(model.query == "worcseter")
        #expect(model.userData.recentSearches.first?.query == "worcseter")
        await model.userData.delete(recent)
        #expect(model.userData.recentSearches.map(\.query) == ["Peabody"])
        await model.userData.clearRecentSearches()
        #expect(model.userData.recentSearches.isEmpty)
    }

    @Test
    internal func `REQ-UI-18 Clear History keeps favorites`() async throws {
        let url = Self.newFile()
        defer { Self.remove(url) }
        let model = await Self.started(with: await Self.data(at: url))
        model.query = "Peabody"
        await model.submit()
        let card = try #require(Self.cards(model).first)
        await model.userData.toggleFavorite(card)
        await model.userData.clearHistory()
        #expect(model.userData.recentSearches.isEmpty)
        #expect(model.userData.favorites.count == 1)
        await model.userData.toggleFavorite(card)
        #expect(model.userData.favorites.isEmpty)
    }

    @Test
    internal func `D-251 a favorite still shows after the dictionary changes`() async throws {
        let url = Self.newFile()
        defer { Self.remove(url) }
        let data = await Self.data(at: url)
        let live = try Entry(
            spelling: "Zzyzx",
            kind: .place,
            pronunciations: [
                try Pronunciation(
                    ipa: "ˈzaɪzəks",
                    language: .americanEnglish,
                    label: .common,
                    sources: [.override],
                    confidence: 1,
                    note: "a made-up name"
                )
            ],
            context: "Zzyzx, California"
        )
        let card = EntryCard(
            position: 0,
            spelling: "Zzyzx",
            kinds: [.place],
            context: "Zzyzx, California",
            detail: nil,
            pronunciations: [],
            entries: [live]
        )
        await data.toggleFavorite(card)
        let item = try #require(data.favorites.first)
        #expect(
            item.key == FavoriteKey(spelling: "Zzyzx", kind: .place, context: "Zzyzx, California"))
        #expect(item.card?.pronunciations.first?.ipa == "ˈzaɪzəks")
        #expect(item.card?.pronunciations.first?.note == "a made-up name")
        await data.remove(item)
        #expect(data.favorites.isEmpty)
    }

    @Test
    internal func `REQ-UI-17 a stored favorite whose copy cannot be read is still listed`()
        async throws
    {
        let url = Self.newFile()
        defer { Self.remove(url) }
        let store = try #require(UserStore.open(url: url))
        try await store.addFavorite(
            spelling: "Peabody",
            kind: .place,
            context: "Peabody, Massachusetts",
            entries: "not a copy",
            at: Self.start
        )
        // R3-7: the row has no card, and shows its kind and context from its key.
        let data = await Self.data(at: url)
        let item = try #require(data.favorites.first)
        #expect(item.card == nil)
        #expect(DisplayTexts.kindLine(of: item) == "Place · Peabody, Massachusetts")
    }

    @Test
    internal func `REQ-USR-2 a card a word and a name share is one favorite, under the name`()
        throws
    {
        let sound = try Pronunciation(
            ipa: "ɹoʊz",
            language: .americanEnglish,
            label: .common,
            sources: [SourceCode(rawValue: "cmudict")],
            confidence: 1
        )
        let word = try Entry(spelling: "rose", kind: .word, pronunciations: [sound])
        let name = try Entry(spelling: "Rose", kind: .name, pronunciations: [sound])
        let card = try #require(CardBuilder(sources: []).cards(for: [word, name]).first)
        #expect(card.entries == [word, name])
        #expect(FavoriteKey(card: card) == FavoriteKey(spelling: "Rose", kind: .name, context: ""))
    }

    @Test
    internal func `REQ-USR-7 a store that cannot be used gives empty lists and keeps nothing`()
        async throws
    {
        let model = await Self.started(with: UserData())
        model.query = "Peabody"
        await model.submit()
        let card = try #require(Self.cards(model).first)
        await model.userData.toggleFavorite(card)
        #expect(model.userData.recentSearches.isEmpty)
        #expect(model.userData.favorites.isEmpty)
        #expect(!model.userData.isFavorite(card))
    }

    @Test
    internal func `REQ-UI-20 the model gives the dictionary's data version and sources`() async {
        let model = await Self.started(with: UserData())
        #expect(model.dataVersion?.isEmpty == false)
        #expect(!model.sources.isEmpty)
    }
}
