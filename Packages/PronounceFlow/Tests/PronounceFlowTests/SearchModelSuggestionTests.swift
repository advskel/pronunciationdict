import PronounceKit
import PronounceStore
import Testing

@testable import PronounceFlow

/// Tests of the suggestions on the search screen, below the screen (`06` §4, REQ-UI-6,
/// REQ-SRCH-5, D-241).
@MainActor
@Suite(.timeLimit(.minutes(1)))
internal struct SearchModelSuggestionTests {
    /// The keys of the stand-in reader, in key order.
    private static let keys = [
        SearchKeyRow(key: "word", popularity: 200, display: "word"),
        SearchKeyRow(key: "world", popularity: 230, display: "world"),
        SearchKeyRow(key: "worcester", popularity: 64, display: "Worcester"),
    ].sorted { $0.key < $1.key }

    /// One step short of the pause of P-SRCH-1.
    private static let almost = Duration.milliseconds(99)

    /// The last step of the pause.
    private static let rest = Duration.milliseconds(1)

    /// The pause of P-SRCH-1.
    private static let pause = Duration.milliseconds(100)

    /// A model on a stand-in reader and a manual clock, started, with its key list loaded.
    ///
    /// - Parameters:
    ///   - reader: The reader.
    ///   - clock: The clock.
    /// - Returns: The model.
    private static func started(_ reader: StubReader, clock: ManualClock) async -> SearchModel {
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

    @Test
    internal func `REQ-UI-6 suggestions come after the pause; until then the area stays`() async {
        let clock = ManualClock()
        let model = await Self.started(StubReader([:], error: nil, keys: Self.keys), clock: clock)
        model.query = "wor"
        #expect(model.content == .hint)
        await clock.waitForSleeper()
        clock.advance(by: Self.almost)
        #expect(clock.sleeperCount == 1)
        #expect(model.content == .hint)
        clock.advance(by: Self.rest)
        await GuessScreen.finished(model.suggesting)
        #expect(model.content == .suggestions(["world", "word", "Worcester"]))
        // The next keystroke keeps them until its own arrive.
        model.query = "worc"
        #expect(model.content == .suggestions(["world", "word", "Worcester"]))
        await Self.finishPause(model, clock)
        #expect(model.content == .suggestions(["Worcester", "word", "world"]))
    }

    @Test
    internal func `REQ-UI-6 with no match the area shows nothing, and an empty field the hint`()
        async
    {
        let clock = ManualClock()
        let model = await Self.started(StubReader([:], error: nil, keys: Self.keys), clock: clock)
        model.query = "qqq"
        await Self.finishPause(model, clock)
        #expect(model.content == .suggestions([]))
        model.query = "wor"
        await clock.waitForSleeper()
        model.query = ""
        #expect(model.content == .hint)
        #expect(clock.sleeperCount == 0)
    }

    @Test
    internal func `REQ-SRCH-5 a new keystroke cancels the search waiting`() async {
        let clock = ManualClock()
        let model = await Self.started(StubReader([:], error: nil, keys: Self.keys), clock: clock)
        model.query = "wo"
        await clock.waitForSleeper()
        let first = model.suggesting
        model.query = "worc"
        await GuessScreen.finished(first)
        #expect(first?.isCancelled == true)
        #expect(model.content == .hint)
        // Only the new keystroke's search waits now.
        await clock.waitForSleeper()
        #expect(clock.sleeperCount == 1)
        await Self.finishPause(model, clock)
        #expect(model.content == .suggestions(["Worcester", "word", "world"]))
    }

    @Test
    internal func `D-241 a tapped suggestion fills the field to P-FB-1, looked up whole`()
        async throws
    {
        let long = String(repeating: "Intergovernmental ", count: 4) + "Rail"
        let entry = try TestEntries.entry(
            long,
            .organization,
            [TestEntries.american("ɹeɪl", ["wikipedia"])],
            context: long,
            detail: nil
        )
        let reader = StubReader([SpellingKeys.searchKey(long): [entry]], error: nil)
        let model = await Self.started(reader, clock: ManualClock())
        await model.submit(suggestion: long)
        #expect(model.query == String(long.prefix(64)))
        guard case .cards(let cards, _) = model.content else {
            Issue.record("no cards: \(model.content)")
            return
        }
        #expect(cards.map(\.spelling) == [long])
    }

    @Test
    internal func `D-380 a tapped suggestion fills the field with its answer, not before`()
        async throws
    {
        let entry = try TestEntries.entry(
            "Worcester",
            .place,
            [TestEntries.american("ˈwʊstɚ", ["wikipedia"])],
            context: "Worcester, Massachusetts",
            detail: nil
        )
        let reader = GatedReader(["worcester": [entry]], holding: "worcester")
        let model = SearchModel(clock: FlowClock(ManualClock())) {
            .success(OpenedDictionary(reader: reader, sources: []))
        }
        await model.start()
        let tap = Task { await model.submit(suggestion: "Worcester") }
        await reader.waitUntilHeld()
        // The field and the cards change in one update of the screen.
        #expect(model.query.isEmpty)
        await reader.release()
        await tap.value
        #expect(model.query == "Worcester")
        guard case .cards(let cards, _) = model.content else {
            Issue.record("no cards: \(model.content)")
            return
        }
        #expect(cards.map(\.spelling) == ["Worcester"])
    }

    @Test
    internal func `D-380 a keystroke during a tapped suggestion's lookup keeps what was typed`()
        async throws
    {
        let entry = try TestEntries.entry(
            "Worcester",
            .place,
            [TestEntries.american("ˈwʊstɚ", ["wikipedia"])],
            context: "Worcester, Massachusetts",
            detail: nil
        )
        let reader = GatedReader(["worcester": [entry]], holding: "worcester")
        let model = SearchModel(clock: FlowClock(ManualClock())) {
            .success(OpenedDictionary(reader: reader, sources: []))
        }
        await model.start()
        let tap = Task { await model.submit(suggestion: "Worcester") }
        await reader.waitUntilHeld()
        model.query = "pea"
        await reader.release()
        await tap.value
        #expect(model.query == "pea")
        if case .cards = model.content {
            Issue.record("the stale answer was shown")
        }
    }

    @Test
    internal func `REQ-UI-24 the last search's time and the key list's load are kept`() async {
        let clock = ManualClock()
        let model = await Self.started(StubReader([:], error: nil, keys: Self.keys), clock: clock)
        #expect(model.suggestionTimes == nil)
        model.query = "wor"
        await Self.finishPause(model, clock)
        let times = model.suggestionTimes
        #expect(times?.search == .zero)
        #expect(times?.listLoad == .zero)
        #expect((times?.listBytes ?? 0) > 0)
    }

    @Test
    internal func `REQ-UI-16 a suggestion read that fails shows the dictionary problem`() async {
        let clock = ManualClock()
        let model = await Self.started(StubReader([:], error: .damaged("read")), clock: clock)
        model.query = "wor"
        await Self.finishPause(model, clock)
        #expect(model.content == .problem(.missingOrDamaged))
    }
}
