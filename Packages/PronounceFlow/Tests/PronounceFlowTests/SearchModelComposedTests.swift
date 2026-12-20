import PronounceKit
import PronounceStore
import Testing

@testable import PronounceFlow

/// Tests of step 5 after the engines gave nothing (D-308): it writes over no newer screen
/// (REQ-FB-8, R4-34), and a failed read shows the dictionary problem (REQ-UI-16, D-366).
@MainActor
@Suite(.timeLimit(.minutes(1)))
internal struct SearchModelComposedTests {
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

    /// The names John and Smith, which only step 5's name of known words reads for
    /// "John Smith".
    ///
    /// - Returns: The entries by key.
    /// - Throws: `EntryError` for a broken rule.
    private static func names() throws -> [String: [Entry]] {
        let john = try TestEntries.entry(
            "John", .name, [TestEntries.american("dʒɑn", ["cmudict"])])
        let smith = try TestEntries.entry(
            "Smith", .name, [TestEntries.american("smɪθ", ["cmudict"])])
        return ["john": [john], "smith": [smith]]
    }

    @Test
    internal func `REQ-FB-8 step 5 that ends after the field was emptied changes nothing`()
        async throws
    {
        let reader = GatedReader(try Self.names(), holding: "smith")
        let model = await Self.started(reader)
        model.query = "John Smith"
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
        let reader = GatedReader(try Self.names(), holding: "smith")
        let model = await Self.started(reader)
        model.query = "John Smith"
        let submitting = Task { await model.submit() }
        await reader.waitUntilHeld()
        // The user submits another query, which the dictionary answers at once.
        model.query = "John"
        await model.submit()
        #expect(GuessScreen.cards(model).map(\.spelling) == ["John"])
        #expect(model.answersShown == 1)
        await reader.release()
        await GuessScreen.finished(submitting)
        #expect(GuessScreen.cards(model).map(\.spelling) == ["John"])
        #expect(model.answersShown == 1)
        #expect(!model.isGuessing)
    }

    @Test
    internal func `D-308 step 5 not overtaken shows the built name`() async throws {
        let reader = GatedReader(try Self.names(), holding: "smith")
        let model = await Self.started(reader)
        model.query = "John Smith"
        let submitting = Task { await model.submit() }
        await reader.waitUntilHeld()
        await reader.release()
        await GuessScreen.finished(submitting)
        #expect(GuessScreen.cards(model).map(\.spelling) == ["John Smith"])
        #expect(GuessScreen.cards(model).first?.builtFrom == ["John", "Smith"])
        #expect(model.answersShown == 1)
    }

    @Test
    internal func `REQ-UI-16 a read that fails in step 5 shows the dictionary problem`()
        async throws
    {
        // D-366 (q): as a failed read in steps 1 to 4 does.
        let damaged = KeyFailingReader(try Self.names(), failing: "smith", error: .damaged("x"))
        let model = await Self.started(damaged)
        model.query = "John Smith"
        await model.submit()
        #expect(model.content == .problem(.missingOrDamaged))
        #expect(!model.isGuessing)
        // A cancelled read is no problem with the file: nothing was built.
        let cancelled = KeyFailingReader(try Self.names(), failing: "smith", error: .cancelled)
        let other = await Self.started(cancelled)
        other.query = "John Smith"
        await other.submit()
        #expect(other.content == .nothingFound(didYouMean: []))
        #expect(!other.isGuessing)
    }
}
