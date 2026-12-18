import Observation
import PronounceKit
import PronounceStore
import Testing

@testable import PronounceFlow

/// Tests of the search screen's state, below the screen (`06` §2 to §4, §8, D-59).
@MainActor
internal struct SearchModelTests {
    /// How long a test waits for work it expects not to happen.
    private static let settling = Duration.milliseconds(100)

    /// A model on the fixture dictionary, started.
    ///
    /// - Returns: The model.
    private static func started() async -> SearchModel {
        // A clock that never moves: these tests are of the lookup, not the suggestions.
        let model = SearchModel(clock: FlowClock(ManualClock())) {
            await OpenedDictionary.open(url: FixtureDictionary.url)
        }
        await model.start()
        return model
    }

    /// A model on a stand-in reader, started.
    ///
    /// - Parameter reader: The reader.
    /// - Returns: The model.
    private static func started(reader: any EntryReading) async -> SearchModel {
        let model = SearchModel(clock: FlowClock(ManualClock())) {
            .success(OpenedDictionary(reader: reader, sources: []))
        }
        await model.start()
        return model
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
    internal func `REQ-UITEST-1 type a word, submit, and see its card with IPA and respelling`()
        async throws
    {
        let model = await Self.started()
        model.query = "Peabody"
        await model.submit()
        guard case .cards(let cards, _) = model.content else {
            Issue.record("no cards: \(model.content)")
            return
        }
        let place = try #require(cards.first { $0.kinds == [.place] })
        #expect(place.pronunciations.first?.ipa == "ˈpibədi")
        #expect(place.pronunciations.first?.respelling == "PEE-buh-dee")
    }

    @Test
    internal func `REQ-FLOW-1 the empty field shows the hint, and typing starts no lookup`()
        async throws
    {
        let model = SearchModel(dictionaryURL: FixtureDictionary.url)
        #expect(model.content == .opening)
        #expect(!model.isSearchEnabled)
        await model.start()
        #expect(model.content == .hint)
        #expect(model.isSearchEnabled)
        await model.start()
        #expect(model.content == .hint)
        // R1-28: a lookup started by typing would read, fail, and show the problem; give one
        // the time to end before looking. The suggestions wait on a clock that does not move.
        let failing = await Self.started(reader: StubReader([:], error: .damaged("read")))
        failing.query = "lead"
        try await Task.sleep(for: Self.settling)
        #expect(failing.content == .hint)
    }

    @Test
    internal func `REQ-UI-2 nothing found says so (R1-27)`() async {
        let model = await Self.started()
        model.query = "blorptastic"
        await model.submit()
        #expect(model.content == .nothingFound(didYouMean: []))
    }

    @Test
    internal func `REQ-FLOW-2 the field takes at most P-FB-1 characters`() async {
        let model = await Self.started()
        let limit = String(repeating: "é", count: 64)
        model.query = String(limit.dropLast())
        #expect(model.query.count == 63)
        model.query = limit
        #expect(model.query == limit)
        model.query = limit + "ab"
        #expect(model.query == limit)
    }

    @Test
    internal func `REQ-FLOW-2 a query with an empty search key does nothing`() async {
        let model = await Self.started(
            reader: StubReader([:], error: .database("must not be read")))
        model.query = "' . -"
        await model.submit()
        #expect(model.content == .hint)
    }

    @Test
    internal func `D-128 the last result stays while typing, and an empty field shows the hint`()
        async
    {
        let model = await Self.started()
        model.query = "lead"
        await model.submit()
        #expect(Self.spellings(model) == ["lead"])
        model.query = "lea"
        #expect(Self.spellings(model) == ["lead"])
        model.query = ""
        #expect(model.content == .hint)
    }

    @Test
    internal func `REQ-DB-3 a missing dictionary disables search`() async {
        let model = SearchModel(dictionaryURL: nil)
        await model.start()
        #expect(model.content == .problem(.missingOrDamaged))
        #expect(!model.isSearchEnabled)
        model.query = "lead"
        await model.submit()
        model.query = ""
        #expect(model.content == .problem(.missingOrDamaged))
    }

    @Test
    internal func `REQ-DB-3 a dictionary that is too new disables search`() async {
        let model = SearchModel { .failure(.tooNew) }
        await model.start()
        #expect(model.content == .problem(.tooNew))
        #expect(!model.isSearchEnabled)
    }

    @Test
    internal func `REQ-UI-16 a read that fails during a lookup shows the dictionary problem`()
        async
    {
        let model = await Self.started(reader: StubReader([:], error: .damaged("row")))
        model.query = "lead"
        await model.submit()
        #expect(model.content == .problem(.missingOrDamaged))
        #expect(!model.isSearchEnabled)
    }

    @Test
    internal func `REQ-FLOW-1 a later submit wins over an earlier one that ends later`()
        async throws
    {
        let lead = try TestEntries.entry("lead", .word, [TestEntries.american("lid", ["amepd"])])
        let the = try TestEntries.entry("the", .word, [TestEntries.american("ði", ["amepd"])])
        let reader = GatedReader(["lead": [lead], "the": [the]], holding: "lead")
        let model = await Self.started(reader: reader)
        model.query = "lead"
        let first = Task { await model.submit() }
        await reader.waitUntilHeld()
        model.query = "the"
        await model.submit()
        #expect(Self.spellings(model) == ["the"])
        await reader.release()
        await first.value
        #expect(Self.spellings(model) == ["the"])
    }

    @Test
    internal func `D-128 emptying the field drops a lookup still running`() async throws {
        let lead = try TestEntries.entry("lead", .word, [TestEntries.american("lid", ["amepd"])])
        let reader = GatedReader(["lead": [lead]], holding: "lead")
        let model = await Self.started(reader: reader)
        model.query = "lead"
        let first = Task { await model.submit() }
        await reader.waitUntilHeld()
        model.query = ""
        await reader.release()
        await first.value
        #expect(model.content == .hint)
    }

    @Test
    internal func `REQ-FLOW-2 a character past the limit still updates the field (R1-23)`() async {
        let model = await Self.started()
        let limit = String(repeating: "a", count: 64)
        model.query = limit
        let changes = ChangeCount()
        withObservationTracking {
            _ = model.query
        } onChange: {
            changes.add()
        }
        model.query = limit + "b"
        #expect(changes.count == 1)
        #expect(model.query == limit)
    }

    @Test
    internal func `REQ-DB-3 a cancelled opening is no problem, and the next start opens (R1-10)`()
        async
    {
        let opened = OpenedDictionary(reader: StubReader([:], error: nil), sources: [])
        let opener = ScriptedOpener([nil, .success(opened)], holdsFirst: false)
        let model = SearchModel { await opener.open() }
        await model.start()
        #expect(model.content == .opening)
        #expect(!model.isSearchEnabled)
        await model.start()
        #expect(model.content == .hint)
        #expect(await opener.calls == 2)
    }

    @Test
    internal func `REQ-DB-3 cancelling the screen's start does not damage the dictionary (R1-10)`()
        async
    {
        let model = SearchModel(dictionaryURL: FixtureDictionary.url)
        let start = Task { await model.start() }
        start.cancel()
        await start.value
        #expect(model.content == .hint || model.content == .opening)
        await model.start()
        #expect(model.content == .hint)
    }

    @Test
    internal func `REQ-UI-16 a cancelled read changes nothing (R1-10)`() async {
        let model = await Self.started(reader: StubReader([:], error: .cancelled))
        model.query = "lead"
        await model.submit()
        #expect(model.content == .hint)
        #expect(model.isSearchEnabled)
    }

    @Test
    internal func `REQ-UI-2 two starts at once open the dictionary once (R1-24)`() async {
        let opened = OpenedDictionary(reader: StubReader([:], error: nil), sources: [])
        let opener = ScriptedOpener([.success(opened)], holdsFirst: true)
        let model = SearchModel { await opener.open() }
        let first = Task { await model.start() }
        await opener.waitUntilHeld()
        let second = Task { await model.start() }
        try? await Task.sleep(for: Self.settling)
        await opener.release()
        await first.value
        await second.value
        #expect(await opener.calls == 1)
        #expect(model.content == .hint)
    }
}
