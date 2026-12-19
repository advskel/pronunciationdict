import Foundation
import PronounceKit
import PronounceStore
import Testing

@testable import PronounceFlow

/// Tests of what the search screen's state does with work that was overtaken, and of what it
/// reads before it shows (`06` §4, REQ-SRCH-5, REQ-UI-6, REQ-UI-7), below the screen (D-59).
@MainActor
@Suite(.timeLimit(.minutes(1)))
internal struct SearchModelStaleTests {
    /// The keys of the stand-in reader, in key order.
    private static let keys = [
        SearchKeyRow(key: "johnsmith", popularity: 64, display: "John Smith"),
        SearchKeyRow(key: "word", popularity: 200, display: "word"),
        SearchKeyRow(key: "world", popularity: 230, display: "world"),
    ]

    /// The pause of P-SRCH-1.
    private static let pause = Duration.milliseconds(100)

    /// A model on a stand-in reader and a manual clock, started, with its key list loaded.
    ///
    /// - Parameters:
    ///   - reader: The reader.
    ///   - clock: The clock.
    /// - Returns: The model.
    private static func started(_ reader: any EntryReading, clock: ManualClock) async
        -> SearchModel
    {
        let keyList = KeyListLoader(clock: FlowClock(clock))
        let model = SearchModel(keyList: keyList, clock: FlowClock(clock)) {
            .success(OpenedDictionary(reader: reader, sources: []))
        }
        await model.start()
        _ = await keyList.finished()
        return model
    }

    /// Lets the pause end and waits for the search it starts.
    ///
    /// - Parameters:
    ///   - model: The model.
    ///   - clock: Its clock.
    private static func finishPause(_ model: SearchModel, _ clock: ManualClock) async {
        await clock.waitForSleeper()
        clock.advance(by: pause)
        await GuessScreen.finished(model.suggesting)
    }

    /// The spellings of the cards a model shows; none when it shows no cards.
    ///
    /// - Parameter model: The model.
    /// - Returns: The spellings.
    private static func spellings(_ model: SearchModel) -> [String] {
        guard case .cards(let cards, _) = model.content else {
            return []
        }
        return cards.map(\.spelling)
    }

    @Test
    internal func `REQ-SRCH-5 a submit during the pause stops the search waiting`() async throws {
        let clock = ManualClock()
        let word = try TestEntries.entry("word", .word, [TestEntries.american("wɝd", ["amepd"])])
        let model = await Self.started(
            StubReader(["word": [word]], error: nil, keys: Self.keys), clock: clock)
        model.query = "word"
        await clock.waitForSleeper()
        let waiting = model.suggesting
        await model.submit()
        #expect(Self.spellings(model) == ["word"])
        // R3-27: the search that waited is cancelled, so no suggestions replace the cards once
        // the pause is over.
        #expect(waiting?.isCancelled == true)
        #expect(clock.sleeperCount == 0)
        clock.advance(by: Self.pause)
        await GuessScreen.finished(waiting)
        await GuessScreen.settle()
        #expect(Self.spellings(model) == ["word"])
        #expect(model.suggestionTimes == nil)
    }

    @Test
    internal func `REQ-SRCH-5 a search overtaken while it reads shows nothing`() async throws {
        let clock = ManualClock()
        let smith = try TestEntries.entry(
            "Smith",
            .person,
            [TestEntries.american("smɪθ", ["wikipedia"])],
            context: "John Smith",
            detail: nil
        )
        let reader = GatedTextReader(
            StubReader([:], error: nil, keys: Self.keys, fullText: [smith]))
        let model = await Self.started(reader, clock: clock)
        // Two words: the search reads the full text, which the reader holds.
        model.query = "john s"
        await clock.waitForSleeper()
        clock.advance(by: Self.pause)
        await reader.waitUntilHeld()
        let overtaken = model.suggesting
        model.query = ""
        #expect(model.content == .hint)
        await reader.release()
        await GuessScreen.finished(overtaken)
        // R3-27: the read ended after the field was emptied; its suggestions are stale.
        #expect(model.content == .hint)
        #expect(model.suggestionTimes == nil)
        // The same search, not overtaken, shows its suggestions.
        model.query = "john s"
        await clock.waitForSleeper()
        clock.advance(by: Self.pause)
        await reader.waitUntilHeld()
        await reader.release()
        await GuessScreen.finished(model.suggesting)
        #expect(model.content == .suggestions(["John Smith"]))
        #expect(model.suggestionTimes != nil)
    }

    @Test
    internal func `REQ-UI-6 a text with no letter or digit shows nothing after the pause`() async {
        let clock = ManualClock()
        let model = await Self.started(StubReader([:], error: nil, keys: Self.keys), clock: clock)
        // R3-28: the old suggestions stay during the pause, as for any text, then go.
        for text in [".", "-", " '", "🙂"] {
            model.query = "wor"
            await Self.finishPause(model, clock)
            #expect(model.content == .suggestions(["world", "word"]))
            model.query = text
            #expect(model.content == .suggestions(["world", "word"]))
            await Self.finishPause(model, clock)
            #expect(model.content == .suggestions([]))
        }
    }

    @Test
    internal func `REQ-UI-7 the recent searches are read before the hint shows`() async throws {
        let url = GuessScreen.newFile()
        defer { GuessScreen.remove(url) }
        let store = try GuessScreen.store(at: url)
        try await store.addRecentSearch(
            "Peabody", key: "peabody", at: Date(timeIntervalSince1970: 0))
        let data = UserData { UserStore.open(url: url) }
        let model = SearchModel(userData: data, clock: FlowClock(ManualClock())) {
            await OpenedDictionary.open(url: FixtureDictionary.url)
        }
        // R3-27: what the lists hold at the moment the opening state ends.
        let readFirst = ChangeCount()
        withObservationTracking {
            _ = model.content
        } onChange: {
            MainActor.assumeIsolated {
                if data.recentSearches.map(\.query) == ["Peabody"] {
                    readFirst.add()
                }
            }
        }
        await model.start()
        #expect(model.content == .hint)
        #expect(readFirst.count == 1)
        #expect(model.showsRecentSearches)
    }
}
