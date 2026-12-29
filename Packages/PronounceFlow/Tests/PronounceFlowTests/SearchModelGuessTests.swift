import Foundation
import PronounceFallback
import PronounceKit
import PronounceStore
import Testing

@testable import PronounceFlow

/// Tests of steps 6 and 7 on the screen's state (`07` §1, §4, §5, `06` §8), below the screen
/// (D-59), with a stand-in small model.
@MainActor
@Suite(.timeLimit(.minutes(1)))
internal struct SearchModelGuessTests {
    /// A fixed time, December 18, 2026, 14:03:22 UTC.
    nonisolated private static let start = Date(timeIntervalSince1970: 1_797_602_602)

    /// The stand-in small model's answers, in Misaki notation.
    nonisolated private static let answers = [
        "zxqvort": "zˈikvˌɔɹt", "blorf": "blˈɔɹf", "walkroute": "wˈɔkɹut",
    ]

    /// A new, empty folder's `user.sqlite`.
    ///
    /// - Returns: The file's place.
    private static func newFile() -> URL {
        FileManager.default.temporaryDirectory
            .appendingPathComponent("PronounceFlowGuessTests-\(UUID().uuidString)")
            .appendingPathComponent("user.sqlite")
    }

    /// Deletes a test's folder.
    ///
    /// - Parameter url: The file whose folder goes.
    private static func remove(_ url: URL) {
        try? FileManager.default.removeItem(at: url.deletingLastPathComponent())
    }

    /// The small model on a stand-in.
    ///
    /// - Parameter log: Where the words it is given are logged.
    /// - Returns: The engine.
    private static func smallModel(log: WordLog) -> SmallModelEngine {
        SmallModelEngine { StubPredictor(answers, log: log) }
    }

    /// A model on the fixture dictionary, keeping its data in a file, started.
    ///
    /// - Parameters:
    ///   - url: The data's file.
    ///   - engines: The engines of step 7.
    /// - Returns: The model.
    private static func started(at url: URL, engines: [any FallbackEngine]) async
        -> SearchModel
    {
        let data = UserData(clock: WallClock { start }) { UserStore.open(url: url) }
        let model = SearchModel(
            userData: data,
            clock: FlowClock(ManualClock()),
            fallback: Fallback(engines: engines)
        ) {
            await OpenedDictionary.open(url: FixtureDictionary.url)
        }
        await model.start()
        return model
    }

    /// The cards a model shows.
    ///
    /// - Parameter model: The model.
    /// - Returns: The cards; none when it shows none.
    private static func cards(_ model: SearchModel) -> [EntryCard] {
        guard case .cards(let cards, _) = model.content else {
            return []
        }
        return cards
    }

    @Test
    internal func `REQ-UITEST-3 a word the dictionary lacks gets a guess, saved for next time`()
        async throws
    {
        let url = Self.newFile()
        defer { Self.remove(url) }
        let log = WordLog()
        let model = await Self.started(at: url, engines: [Self.smallModel(log: log)])
        model.query = "Zxqvort"
        await GuessScreen.submit(model)
        let card = try #require(Self.cards(model).first)
        #expect(Self.cards(model).count == 1)
        #expect(card.spelling == "Zxqvort")
        #expect(card.kinds.isEmpty)
        let pronunciation = try #require(card.pronunciations.first)
        #expect(pronunciation.label == .guess)
        #expect(pronunciation.ipa == "ˈzikˌvɔɹt")
        #expect(pronunciation.respelling != nil)
        #expect(pronunciation.flags == [.mayBeWrong])
        // D-259: the engine is named in words, and the line links nothing (D-378).
        #expect(pronunciation.sourceNames == ["Small on-phone model"])
        #expect(DisplayTexts.sourceLine(of: pronunciation) == "Small on-phone model")
        #expect(DisplayTexts.sourceLabel(of: pronunciation).runs.allSatisfy { $0.link == nil })
        #expect(
            String(localized: DisplayTexts.text(of: .mayBeWrong, on: pronunciation))
                == "Not in the dictionary. This pronunciation is an AI guess and may be wrong.")
        // D-529: no source gave it, so there is no Sources button.
        #expect(!card.hasSources)
        #expect(log.all == ["zxqvort"])
        // REQ-SAVE-1, step 6: the second time, the saved answer shows without asking.
        model.query = "zxqvort"
        await GuessScreen.submit(model)
        #expect(Self.cards(model).first?.pronunciations.first?.ipa == "ˈzikˌvɔɹt")
        #expect(log.all == ["zxqvort"])
        // REQ-USR-1: a guessed query is kept in the recent searches.
        #expect(model.userData.recentSearches.map(\.query) == ["zxqvort"])
    }

    @Test
    internal func `D-308 a model's answer comes before a compound, built only without one`()
        async throws
    {
        let url = Self.newFile()
        defer { Self.remove(url) }
        let model = await Self.started(at: url, engines: [Self.smallModel(log: WordLog())])
        model.query = "walkroute"
        await GuessScreen.submit(model)
        let guessed = try #require(Self.cards(model).first?.pronunciations.first)
        #expect(guessed.label == .guess)
        #expect(guessed.ipa == "ˈwɔkɹut")
        // With no engine to answer, step 5 builds it from its parts, and it is kept.
        let other = Self.newFile()
        defer { Self.remove(other) }
        let alone = await Self.started(at: other, engines: [])
        alone.query = "walkroute"
        await GuessScreen.submit(alone)
        let card = try #require(Self.cards(alone).first)
        #expect(card.builtFrom == ["walk", "route"])
        #expect(card.pronunciations.first?.ipa == "ˈwɔˌkɹut")
        #expect(!alone.isGuessing)
        #expect(alone.userData.recentSearches.map(\.query) == ["walkroute"])
    }

    @Test
    internal func `D-393 a name of known words shows before the engines ask`() async throws {
        let url = Self.newFile()
        defer { Self.remove(url) }
        let log = WordLog()
        let model = await Self.started(at: url, engines: [Self.smallModel(log: log)])
        model.query = "Mary Peabody"
        await GuessScreen.submit(model)
        let card = try #require(Self.cards(model).first)
        #expect(card.builtFrom == ["Mary", "Peabody"])
        #expect(log.all.isEmpty)
        #expect(!model.isGuessing)
    }

    @Test
    internal func `REQ-UI-23 nothing found when no engine answers, and nothing is saved`()
        async throws
    {
        let url = Self.newFile()
        defer { Self.remove(url) }
        let log = WordLog()
        let model = await Self.started(at: url, engines: [Self.smallModel(log: log)])
        model.query = "Zoëlla"
        await GuessScreen.submit(model)
        #expect(model.content == .nothingFound(didYouMean: []))
        #expect(log.all.isEmpty)
        let store = try #require(UserStore.open(url: url))
        #expect(try await store.savedAnswerKeys().isEmpty)
    }

    @Test
    internal func `REQ-FLOW-3 Did you mean words stay above a guess`() async {
        let url = Self.newFile()
        defer { Self.remove(url) }
        let model = await Self.started(at: url, engines: [GuessEngine("one", ipa: "ˈpɔɹsɛstɚ")])
        model.query = "porcester"
        await GuessScreen.submit(model)
        guard case .cards(let cards, let didYouMean) = model.content else {
            Issue.record("no cards: \(model.content)")
            return
        }
        #expect(didYouMean == ["Worcester"])
        #expect(cards.first?.pronunciations.first?.label == .guess)
    }

    @Test
    internal func `REQ-FLOW-3 the dictionary's answer comes before any engine`() async {
        let url = Self.newFile()
        defer { Self.remove(url) }
        let engine = GuessEngine("one", ipa: "blɔɹf")
        let model = await Self.started(at: url, engines: [engine])
        model.query = "Peabody"
        await GuessScreen.submit(model)
        #expect(Self.cards(model).allSatisfy { $0.pronunciations.first?.label != .guess })
        #expect(engine.askCount == 0)
    }

    @Test
    internal func `REQ-SAVE-2 an engine that did not answer before is asked in the background`()
        async throws
    {
        let url = Self.newFile()
        defer { Self.remove(url) }
        let first = GuessEngine("first", ipa: "blɔɹf")
        let before = await Self.started(at: url, engines: [first])
        before.query = "blorf"
        await GuessScreen.submit(before)
        #expect(first.askCount == 1)
        let second = GuessEngine("second", ipa: "blɔɹv")
        let model = await Self.started(at: url, engines: [first, second])
        model.query = "blorf"
        await GuessScreen.submit(model)
        // The saved answer shows at once; the refresh may finish before or after this point.
        await GuessScreen.finished(model.refreshing)
        // D-268: the answers share one card, in the engines' order.
        #expect(Self.cards(model).map { $0.pronunciations.map(\.ipa) } == [["blɔɹf", "blɔɹv"]])
        #expect(first.askCount == 1)
        #expect(second.askCount == 1)
        // The saved answer now names both engines, so a third look asks neither.
        let store = try #require(UserStore.open(url: url))
        #expect(try await store.savedAnswer(key: "blorf")?.engines == "first,second")
        await GuessScreen.submit(model)
        await GuessScreen.finished(model.refreshing)
        #expect(second.askCount == 1)
    }

    @Test
    internal func `REQ-SAVE-2 a late answer changes nothing once the result is gone`()
        async
    {
        let url = Self.newFile()
        defer { Self.remove(url) }
        let first = GuessEngine("first", ipa: "blɔɹf")
        let before = await Self.started(at: url, engines: [first])
        before.query = "blorf"
        await GuessScreen.submit(before)
        let (gate, open) = AsyncStream<Void>.makeStream()
        let late = GuessEngine("second", ipa: "blɔɹv", gate: gate)
        let model = await Self.started(at: url, engines: [first, late])
        model.query = "blorf"
        await GuessScreen.submit(model)
        let shown = model.content
        #expect(Self.cards(model).map { $0.pronunciations.map(\.ipa) } == [["blɔɹf"]])
        model.query = "blorfs"
        open.yield()
        await GuessScreen.finished(model.refreshing)
        #expect(late.askCount == 1)
        #expect(model.content == shown)
    }

    @Test
    internal func `REQ-SAVE-3 a saved answer goes once the dictionary has its key`() async throws {
        let url = Self.newFile()
        defer { Self.remove(url) }
        let store = try #require(UserStore.open(url: url))
        for key in ["peabody", "zxqvort"] {
            try await store.saveAnswer(
                key: key, query: key, records: "[]", engines: "", at: Self.start)
        }
        let model = await Self.started(at: url, engines: [])
        await GuessScreen.finished(model.sweeping)
        #expect(try await store.savedAnswerKeys() == ["zxqvort"])
    }

    @Test
    internal func `REQ-SAVE-3 a key the key list lacks is looked for in the dictionary`()
        async throws
    {
        let url = Self.newFile()
        defer { Self.remove(url) }
        let store = try #require(UserStore.open(url: url))
        for key in ["listed", "unlisted", "zxqvort"] {
            try await store.saveAnswer(
                key: key, query: key, records: "[]", engines: "", at: Self.start)
        }
        // D-404: the dictionary has an entry whose key the list leaves out. The stub has none for
        // the listed key, which goes without a read.
        let entry = try TestEntries.said("Unlisted", .name, ["ʌnˈlɪstɪd"])
        var list = SearchKeyList()
        try list.append(key: "listed", popularity: 1, display: "listed")
        let loaded = LoadedKeyList(list: list, loadTime: .zero)
        let data = UserData { UserStore.open(url: url) }
        let guesses = await data.guesses(asking: Fallback(engines: []))
        await guesses.sweep(
            keyList: loaded, reader: StubReader([:], error: .damaged("read")))
        #expect(try await store.savedAnswerKeys() == ["unlisted", "zxqvort"])
        await guesses.sweep(
            keyList: loaded, reader: StubReader(["unlisted": [entry]], error: nil))
        #expect(try await store.savedAnswerKeys() == ["zxqvort"])
    }

    @Test
    internal func `REQ-USR-7 without the phone's data, a guess still shows and nothing is saved`()
        async
    {
        let log = WordLog()
        let model = SearchModel(
            clock: FlowClock(ManualClock()),
            fallback: Fallback(engines: [Self.smallModel(log: log)])
        ) {
            await OpenedDictionary.open(url: FixtureDictionary.url)
        }
        await model.start()
        model.query = "blorf"
        await GuessScreen.submit(model)
        await GuessScreen.submit(model)
        #expect(Self.cards(model).first?.pronunciations.first?.ipa == "blɔɹf")
        #expect(log.all == ["blorf", "blorf"])
    }
}
