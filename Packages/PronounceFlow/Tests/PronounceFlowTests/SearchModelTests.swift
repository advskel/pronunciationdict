import PronounceKit
import PronounceStore
import Testing

@testable import PronounceFlow

/// Tests of the search screen's state, below the screen (`06` §2 to §4, §8, D-59).
@MainActor
internal struct SearchModelTests {
    /// A model on the fixture dictionary, started.
    ///
    /// - Returns: The model.
    private static func started() async -> SearchModel {
        let model = SearchModel(dictionaryURL: FixtureDictionary.url)
        await model.start()
        return model
    }

    /// A model on a stand-in reader, started.
    ///
    /// - Parameter reader: The reader.
    /// - Returns: The model.
    private static func started(reader: any EntryReading) async -> SearchModel {
        let model = SearchModel { .success(OpenedDictionary(reader: reader, sources: [])) }
        await model.start()
        return model
    }

    /// The spellings of the cards a model shows; none when it shows no cards.
    ///
    /// - Parameter model: The model.
    /// - Returns: The spellings.
    private static func spellings(_ model: SearchModel) -> [String] {
        guard case .cards(let cards) = model.content else {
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
        guard case .cards(let cards) = model.content else {
            Issue.record("no cards: \(model.content)")
            return
        }
        let place = try #require(cards.first { $0.kinds == [.place] })
        #expect(place.pronunciations.first?.ipa == "ˈpibədi")
        #expect(place.pronunciations.first?.respelling == "PEE-buh-dee")
    }

    @Test
    internal func `REQ-FLOW-1 the empty field shows the hint, and typing starts no lookup`() async {
        let model = SearchModel(dictionaryURL: FixtureDictionary.url)
        #expect(model.content == .opening)
        #expect(!model.isSearchEnabled)
        await model.start()
        #expect(model.content == .hint)
        #expect(model.isSearchEnabled)
        model.query = "lead"
        #expect(model.content == .hint)
        await model.start()
        #expect(model.content == .hint)
    }

    @Test
    internal func `REQ-UI-16 nothing found says so`() async {
        let model = await Self.started()
        model.query = "blorptastic"
        await model.submit()
        #expect(model.content == .nothingFound)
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
        let model = SearchModel { .failure(DictionaryProblem(.unsupportedSchemaVersion("2"))) }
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
}
