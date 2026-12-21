import PronounceKit
import PronounceStore
import Testing

@testable import PronounceFlow

/// Tests of step 5 after the engines gave nothing (D-308): it writes over no newer screen
/// (REQ-FB-8, R4-34), and a failed read shows the dictionary problem (REQ-UI-16, D-366).
@MainActor
@Suite(.timeLimit(.minutes(1)))
internal struct SearchModelComposedTests {
    /// The parts' search keys, whose popularity a compound needs (D-278).
    private static let partKeys = [
        SearchKeyRow(key: "route", popularity: 120, display: "route"),
        SearchKeyRow(key: "walk", popularity: 140, display: "walk"),
    ]

    /// A model on a stand-in reader, started, with its empty key list loaded and no engine.
    ///
    /// - Parameter reader: The reader.
    /// - Returns: The model.
    private static func started(_ reader: any EntryReading) async -> SearchModel {
        let clock = ManualClock()
        let keyList = KeyListLoader(clock: FlowClock(clock))
        let model = SearchModel(keyList: keyList, clock: FlowClock(clock)) {
            .success(OpenedDictionary(reader: reader, sources: []))
        }
        await model.start()
        _ = await keyList.finished()
        return model
    }

    /// The words walk and route, which only step 5's compound reads for "walkroute", after
    /// the engines (D-308).
    ///
    /// - Returns: The entries by key.
    /// - Throws: `EntryError` for a broken rule.
    private static func parts() throws -> [String: [Entry]] {
        let walk = try TestEntries.entry(
            "walk", .word, [TestEntries.american("wɔk", ["cmudict"])])
        let route = try TestEntries.entry(
            "route", .word, [TestEntries.american("ɹut", ["cmudict"])])
        return ["walk": [walk], "route": [route]]
    }

    @Test
    internal func `REQ-FB-8 step 5 that ends after the field was emptied changes nothing`()
        async throws
    {
        let reader = GatedReader(try Self.parts(), keys: Self.partKeys, holding: "route")
        let model = await Self.started(reader)
        model.query = "walkroute"
        let submitting = Task { await model.submit() }
        await reader.waitUntilHeld()
        #expect(model.content == .guessing(didYouMean: []))
        // The user empties the field while step 5 reads.
        model.query = ""
        #expect(model.content == .hint)
        await reader.release()
        await GuessScreen.finished(submitting)
        #expect(model.content == .hint)
        #expect(model.answersShown == 0)
    }

    @Test
    internal func `REQ-FB-8 step 5 that ends after a newer answer leaves its cards`()
        async throws
    {
        let reader = GatedReader(try Self.parts(), keys: Self.partKeys, holding: "route")
        let model = await Self.started(reader)
        model.query = "walkroute"
        let submitting = Task { await model.submit() }
        await reader.waitUntilHeld()
        // The user submits another query, which the dictionary answers at once.
        model.query = "walk"
        await model.submit()
        #expect(GuessScreen.cards(model).map(\.spelling) == ["walk"])
        #expect(model.answersShown == 1)
        await reader.release()
        await GuessScreen.finished(submitting)
        #expect(GuessScreen.cards(model).map(\.spelling) == ["walk"])
        #expect(model.answersShown == 1)
        #expect(!model.isGuessing)
    }

    @Test
    internal func `D-308 step 5 not overtaken shows the built compound`() async throws {
        let reader = GatedReader(try Self.parts(), keys: Self.partKeys, holding: "route")
        let model = await Self.started(reader)
        model.query = "walkroute"
        let submitting = Task { await model.submit() }
        await reader.waitUntilHeld()
        await reader.release()
        await GuessScreen.finished(submitting)
        #expect(GuessScreen.cards(model).map(\.spelling) == ["walkroute"])
        #expect(GuessScreen.cards(model).first?.builtFrom == ["walk", "route"])
        #expect(model.answersShown == 1)
    }

    @Test
    internal func `REQ-UI-16 a read that fails in step 5 shows the dictionary problem`()
        async throws
    {
        // D-366 (q): as a failed read in steps 1 to 4 does.
        let damaged = KeyFailingReader(
            try Self.parts(), keys: Self.partKeys, failing: "route", error: .damaged("x"))
        let model = await Self.started(damaged)
        model.query = "walkroute"
        await model.submit()
        #expect(model.content == .problem(.missingOrDamaged))
        #expect(!model.isGuessing)
        // A cancelled read is no problem with the file: nothing was built.
        let cancelled = KeyFailingReader(
            try Self.parts(), keys: Self.partKeys, failing: "route", error: .cancelled)
        let other = await Self.started(cancelled)
        other.query = "walkroute"
        await other.submit()
        #expect(other.content == .nothingFound(didYouMean: []))
        #expect(!other.isGuessing)
    }
}
