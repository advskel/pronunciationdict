import Foundation
import PronounceFallback
import PronounceStore
import Testing

@testable import PronounceFlow

/// Tests of which engines a saved answer names and which are asked again (`07` §5, REQ-SAVE-1,
/// REQ-SAVE-2, D-262, D-269, D-284), below the screen (D-59), with stand-in engines.
@MainActor
@Suite(.timeLimit(.minutes(1)))
internal struct SearchModelSavedAnswerTests {
    /// The engines column of the answer saved for *blorf*.
    ///
    /// - Parameter url: The data's file.
    /// - Returns: The column's text, or nil when nothing is saved.
    /// - Throws: An error if the store cannot be read.
    private static func savedEngines(at url: URL) async throws -> String? {
        try await GuessScreen.store(at: url).savedAnswer(key: "blorf")?.engines
    }

    /// How often each of some engines was asked.
    ///
    /// - Parameter engines: The engines.
    /// - Returns: Their ask counts, in the same order.
    private static func asks(_ engines: ProbeEngine...) -> [Int] {
        engines.map(\.askCount)
    }

    /// Submits *blorf* on a new model with some engines, and waits for any background ask.
    ///
    /// - Parameters:
    ///   - url: The data's file.
    ///   - engines: The engines.
    /// - Returns: The model.
    private static func submitted(at url: URL, engines: [any FallbackEngine]) async
        -> SearchModel
    {
        let model = await GuessScreen.started(at: url, engines: engines)
        model.query = "blorf"
        await GuessScreen.submit(model)
        await GuessScreen.finished(model.refreshing)
        return model
    }

    @Test
    internal func `D-284 a saved answer names every engine that was asked, silent ones too`()
        async throws
    {
        let url = GuessScreen.newFile()
        defer { GuessScreen.remove(url) }
        let first = ProbeEngine("first", ipa: "blɔɹf")
        let silent = ProbeEngine("silent", ipa: nil)
        let away = ProbeEngine("away", ipa: "blɔɹv")
        away.setAvailable(false)
        let model = await Self.submitted(at: url, engines: [first, silent, away])
        #expect(GuessScreen.shown(model) == [["blɔɹf"]])
        // (a): the silent engine was asked; the unavailable one was not.
        let saved = try await Self.savedEngines(at: url)
        #expect(saved == "first,silent")
        #expect(Self.asks(first, silent, away) == [1, 1, 0])
    }

    @Test
    internal func `D-284 only an engine not asked before and available now is asked again`()
        async throws
    {
        let url = GuessScreen.newFile()
        defer { GuessScreen.remove(url) }
        let first = ProbeEngine("first", ipa: "blɔɹf")
        let silent = ProbeEngine("silent", ipa: nil)
        let away = ProbeEngine("away", ipa: "blɔɹv")
        away.setAvailable(false)
        let engines: [any FallbackEngine] = [first, silent, away]
        _ = await Self.submitted(at: url, engines: engines)
        // (b): the silent engine was asked then, and the other is still unavailable: no ask,
        // and no mark.
        let checks = away.checkCount
        let second = await Self.submitted(at: url, engines: engines)
        #expect(Self.asks(first, silent, away) == [1, 1, 0])
        #expect(!second.isGuessing)
        // R3-27: its availability is checked once, to see that no engine is new. No ask is
        // started for it, which would check it once more and put the mark up meanwhile.
        #expect(away.checkCount == checks + 1)
        let saved = try await Self.savedEngines(at: url)
        #expect(saved == "first,silent")
        // Now it is available: it alone is asked, once.
        away.setAvailable(true)
        let third = await Self.submitted(at: url, engines: engines)
        #expect(Self.asks(first, silent, away) == [1, 1, 1])
        #expect(GuessScreen.shown(third) == [["blɔɹf", "blɔɹv"]])
        let later = try await Self.savedEngines(at: url)
        #expect(later == "first,silent,away")
        let fourth = await Self.submitted(at: url, engines: engines)
        #expect(Self.asks(first, silent, away) == [1, 1, 1])
        #expect(GuessScreen.shown(fourth) == [["blɔɹf", "blɔɹv"]])
    }

    @Test
    internal func `D-284 a new engine that gives nothing is asked once, not at every look`()
        async throws
    {
        let url = GuessScreen.newFile()
        defer { GuessScreen.remove(url) }
        let first = ProbeEngine("first", ipa: "blɔɹf")
        _ = await Self.submitted(at: url, engines: [first])
        let silent = ProbeEngine("silent", ipa: nil)
        for _ in 0..<3 {
            let model = await Self.submitted(at: url, engines: [first, silent])
            #expect(GuessScreen.shown(model) == [["blɔɹf"]])
        }
        #expect(Self.asks(first, silent) == [1, 1])
        let saved = try await Self.savedEngines(at: url)
        #expect(saved == "first,silent")
    }

    @Test
    internal func `D-284 an answer from an engine this build lacks is shown as saved`()
        async throws
    {
        let url = GuessScreen.newFile()
        defer { GuessScreen.remove(url) }
        let first = ProbeEngine("first", ipa: "blɔɹf")
        let gone = ProbeEngine("gone", ipa: "blɔɹv")
        _ = await Self.submitted(at: url, engines: [first, gone])
        // (c): the next build has only the first engine.
        let model = await Self.submitted(at: url, engines: [first])
        #expect(GuessScreen.shown(model) == [["blɔɹf", "blɔɹv"]])
        #expect(Self.asks(first, gone) == [1, 1])
        let saved = try await Self.savedEngines(at: url)
        #expect(saved == "first,gone")
    }

    @Test
    internal func `D-284 a query submitted again while its engines answer joins that ask`()
        async throws
    {
        let url = GuessScreen.newFile()
        defer { GuessScreen.remove(url) }
        let (gate, open) = AsyncStream<Void>.makeStream()
        let first = ProbeEngine("first", ipa: "blɔɹf")
        let late = ProbeEngine("late", ipa: "blɔɹv", replyGate: gate)
        let model = await GuessScreen.started(at: url, engines: [first, late])
        model.query = "blorf"
        let submitting = Task { await model.submit() }
        await GuessScreen.until { GuessScreen.shown(model) == [["blɔɹf"]] && model.isGuessing }
        // (d): return pressed again, then the field changed and the query typed once more.
        let again = Task { await model.submit() }
        await GuessScreen.settle()
        model.query = "blor"
        #expect(!model.isGuessing)
        model.query = "Blorf"
        let third = Task { await model.submit() }
        await GuessScreen.until { model.isGuessing }
        #expect(GuessScreen.shown(model) == [["blɔɹf"]])
        #expect(Self.asks(first, late) == [1, 1])
        open.yield()
        for task in [submitting, again, third] {
            await GuessScreen.finished(task)
        }
        // The joined ask's answers show in the last submit's result.
        #expect(GuessScreen.shown(model) == [["blɔɹf", "blɔɹv"]])
        #expect(!model.isGuessing)
        #expect(Self.asks(first, late) == [1, 1])
        let saved = try await Self.savedEngines(at: url)
        #expect(saved == "first,late")
        // The list keeps the query as last typed (REQ-USR-1).
        #expect(model.userData.recentSearches.map(\.query) == ["Blorf"])
    }

    @Test
    internal func `D-284 a saved answer shown again while it is asked about joins that ask`()
        async
    {
        let url = GuessScreen.newFile()
        defer { GuessScreen.remove(url) }
        let first = ProbeEngine("first", ipa: "blɔɹf")
        _ = await Self.submitted(at: url, engines: [first])
        let (gate, open) = AsyncStream<Void>.makeStream()
        let late = ProbeEngine("late", ipa: "blɔɹv", replyGate: gate)
        let model = await GuessScreen.started(at: url, engines: [first, late])
        model.query = "blorf"
        await GuessScreen.submit(model)
        await GuessScreen.until { model.isGuessing && late.askCount == 1 }
        let asking = model.refreshing
        model.query = "blor"
        #expect(!model.isGuessing)
        model.query = "blorf"
        await GuessScreen.submit(model)
        // The mark shows again at once: the ask under way is this result's.
        #expect(model.isGuessing)
        await GuessScreen.settle()
        #expect(late.askCount == 1)
        open.yield()
        await GuessScreen.finished(asking)
        #expect(GuessScreen.shown(model) == [["blɔɹf", "blɔɹv"]])
        #expect(!model.isGuessing)
        #expect(Self.asks(first, late) == [1, 1])
    }

    @Test
    internal func `D-269 the mark of a background ask does not show once the user moved on`()
        async throws
    {
        let url = GuessScreen.newFile()
        defer { GuessScreen.remove(url) }
        let first = ProbeEngine("first", ipa: "blɔɹf")
        _ = await Self.submitted(at: url, engines: [first])
        let (checkGate, check) = AsyncStream<Void>.makeStream()
        let (replyGate, reply) = AsyncStream<Void>.makeStream()
        let late = ProbeEngine(
            "late", ipa: "blɔɹv", replyGate: replyGate, availabilityGate: checkGate)
        let model = await GuessScreen.started(at: url, engines: [first, late])
        model.query = "blorf"
        await GuessScreen.submit(model)
        // The check for a new engine is held; the user types on.
        await GuessScreen.until { late.checkCount == 1 }
        #expect(!model.isGuessing)
        model.query = "blorfs"
        let shown = model.content
        // Every later check goes through; the ask itself is held.
        for _ in 0..<3 {
            check.yield()
        }
        await GuessScreen.until { late.askCount == 1 }
        await GuessScreen.settle()
        // R3-27: the result is gone, so no mark shows for its ask.
        #expect(!model.isGuessing)
        reply.yield()
        await GuessScreen.finished(model.refreshing)
        #expect(!model.isGuessing)
        #expect(model.content == shown)
        // D-270: the answer is saved all the same.
        let saved = try await Self.savedEngines(at: url)
        #expect(saved == "first,late")
    }

    @Test
    internal func `D-262 showing a saved answer marks it used`() async throws {
        let url = GuessScreen.newFile()
        defer { GuessScreen.remove(url) }
        let first = ProbeEngine("first", ipa: "blɔɹf")
        _ = await Self.submitted(at: url, engines: [first])
        let store = try GuessScreen.store(at: url)
        let saved = try #require(try await store.savedAnswer(key: "blorf"))
        // R3-27: step 6 marks the answer used, at a time after its saving (REQ-USR-4), so it
        // is the last to go when P-FB-5 is reached.
        _ = await Self.submitted(at: url, engines: [first])
        let used = try #require(try await store.savedAnswer(key: "blorf"))
        #expect(used.usedAt > saved.usedAt)
        #expect(used.updatedAt == saved.updatedAt)
        #expect(first.askCount == 1)
    }
}
