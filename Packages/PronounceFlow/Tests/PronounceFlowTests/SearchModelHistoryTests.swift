import Foundation
import PronounceFallback
import PronounceKit
import PronounceStore
import Testing

@testable import PronounceFlow

/// Tests of what a guess still under way keeps once the history was cleared or other searches
/// were made (REQ-USR-1, REQ-PRIV-5, REQ-UI-18, D-253, D-276), below the screen (D-59), with
/// stand-ins for both models.
@MainActor
@Suite(.timeLimit(.minutes(1)))
internal struct SearchModelHistoryTests {
    /// A model on the fixture dictionary with the stand-in small model and a stand-in of
    /// Apple's model that answers when the test lets it.
    ///
    /// - Parameters:
    ///   - url: The data's file.
    ///   - ipa: What Apple's stand-in answers.
    /// - Returns: The model, and what lets Apple's answer go.
    private static func started(at url: URL, apple ipa: String) async
        -> (SearchModel, AsyncStream<Void>.Continuation)
    {
        let (gate, open) = AsyncStream<Void>.makeStream()
        let apple = GuessEngine(AppleModelEngine.code.rawValue, ipa: ipa, gate: gate)
        let model = await GuessScreen.started(
            at: url, engines: [GuessScreen.smallModel(log: WordLog()), apple])
        return (model, open)
    }

    /// The recent searches a model's data lists.
    ///
    /// - Parameter model: The model.
    /// - Returns: The queries, newest first.
    private static func recents(_ model: SearchModel) -> [String] {
        model.userData.recentSearches.map(\.query)
    }

    @Test
    internal func `D-276 after Clear History, a guess under way brings nothing back`() async throws
    {
        let url = GuessScreen.newFile()
        defer { GuessScreen.remove(url) }
        let (model, open) = await Self.started(at: url, apple: "blɔɹv")
        model.query = "blorf"
        let submitting = Task { await model.submit() }
        // The small model's card shows, and the query is kept with it, while Apple's model
        // still answers.
        await GuessScreen.until {
            GuessScreen.shown(model) == [["blɔɹf"]] && Self.recents(model) == ["blorf"]
        }
        await model.userData.clearHistory()
        #expect(Self.recents(model).isEmpty)
        open.yield()
        await GuessScreen.finished(submitting)
        // The card on screen takes Apple's answer; the history stays empty (R3-5).
        #expect(GuessScreen.shown(model) == [["blɔɹf", "blɔɹv"]])
        #expect(Self.recents(model).isEmpty)
        let store = try GuessScreen.store(at: url)
        #expect(try await store.recentSearches().isEmpty)
        #expect(try await store.savedAnswerKeys().isEmpty)
    }

    @Test
    internal func `D-276 a query whose first answer comes after Clear History is not kept`()
        async throws
    {
        let url = GuessScreen.newFile()
        defer { GuessScreen.remove(url) }
        // The small model reads no ë, so only Apple's stand-in answers.
        let (model, open) = await Self.started(at: url, apple: "zoʊˈɛlə")
        model.query = "Zoëlla"
        let submitting = Task { await model.submit() }
        await GuessScreen.until { model.content == .guessing(didYouMean: []) && model.isGuessing }
        await model.userData.clearHistory()
        open.yield()
        await GuessScreen.finished(submitting)
        #expect(GuessScreen.shown(model) == [["zoʊˈɛlə"]])
        #expect(Self.recents(model).isEmpty)
        let store = try GuessScreen.store(at: url)
        #expect(try await store.recentSearches().isEmpty)
        #expect(try await store.savedAnswerKeys().isEmpty)
        // The list's own Clear is not Clear History: it deletes no saved answer, so the
        // answers of a guess under way are saved.
        model.query = "Zoëlle"
        let again = Task { await model.submit() }
        await GuessScreen.until { model.content == .guessing(didYouMean: []) && model.isGuessing }
        await model.userData.clearRecentSearches()
        open.yield()
        await GuessScreen.finished(again)
        #expect(try await store.savedAnswerKeys() == ["zoelle"])
    }

    @Test
    internal func `D-286 a query whose first answer comes after the list's Clear is not kept`()
        async throws
    {
        let url = GuessScreen.newFile()
        defer { GuessScreen.remove(url) }
        let (model, open) = await Self.started(at: url, apple: "zoʊˈɛl")
        model.query = "Zoëlle"
        let submitting = Task { await model.submit() }
        await GuessScreen.until { model.content == .guessing(didYouMean: []) && model.isGuessing }
        await model.userData.clearRecentSearches()
        open.yield()
        await GuessScreen.finished(submitting)
        #expect(GuessScreen.shown(model) == [["zoʊˈɛl"]])
        #expect(Self.recents(model).isEmpty)
        let store = try GuessScreen.store(at: url)
        #expect(try await store.recentSearches().isEmpty)
        // The list's Clear keeps saved answers, so the guess's answer is saved.
        #expect(try await store.savedAnswerKeys() == ["zoelle"])
    }

    @Test
    internal func `D-276 after Clear History, the background ask of a saved answer saves nothing`()
        async throws
    {
        let url = GuessScreen.newFile()
        defer { GuessScreen.remove(url) }
        let small = GuessScreen.smallModel(log: WordLog())
        let before = await GuessScreen.started(at: url, engines: [small])
        before.query = "blorf"
        await GuessScreen.submit(before)
        let (model, open) = await Self.started(at: url, apple: "blɔɹv")
        model.query = "blorf"
        await GuessScreen.submit(model)
        await GuessScreen.until { model.isGuessing }
        await model.userData.clearHistory()
        open.yield()
        await GuessScreen.finished(model.refreshing)
        #expect(GuessScreen.shown(model) == [["blɔɹf", "blɔɹv"]])
        let store = try GuessScreen.store(at: url)
        #expect(try await store.savedAnswerKeys().isEmpty)
        #expect(try await store.recentSearches().isEmpty)
    }

    @Test
    internal func `D-276 a guess that ends after a later search stays below it in the list`()
        async throws
    {
        let url = GuessScreen.newFile()
        defer { GuessScreen.remove(url) }
        let (model, open) = await Self.started(at: url, apple: "blɔɹv")
        model.query = "blorf"
        let guessing = Task { await model.submit() }
        await GuessScreen.until { GuessScreen.shown(model) == [["blɔɹf"]] }
        model.query = "Peabody"
        await GuessScreen.submit(model)
        #expect(Self.recents(model) == ["Peabody", "blorf"])
        open.yield()
        await GuessScreen.finished(guessing)
        // R3-5: Apple's late answer does not move the earlier query above the later one.
        #expect(Self.recents(model) == ["Peabody", "blorf"])
        let store = try GuessScreen.store(at: url)
        #expect(try await store.recentSearches().map(\.query) == ["Peabody", "blorf"])
        #expect(try await store.savedAnswer(key: "blorf")?.engines == "small-model,apple-model")
    }

    @Test
    internal func `D-276 a late query and the searches after it keep their own times`()
        async throws
    {
        let url = GuessScreen.newFile()
        defer { GuessScreen.remove(url) }
        let (gate, open) = AsyncStream<Void>.makeStream()
        let apple = GuessEngine(AppleModelEngine.code.rawValue, ipa: "zoʊˈɛlə", gate: gate)
        // Every time read is a new whole second, so a time the store had to move on by a
        // millisecond, to keep it the newest, shows.
        let time = TickingTime()
        let model = await GuessScreen.started(
            at: url,
            engines: [GuessScreen.smallModel(log: WordLog()), apple],
            clock: ManualClock(),
            time: WallClock { time.next() }
        )
        model.query = "lead"
        await GuessScreen.submit(model)
        model.query = "Zoëlla"
        let guessing = Task { await model.submit() }
        await GuessScreen.until { model.content == .guessing(didYouMean: []) && model.isGuessing }
        model.query = "Peabody"
        await GuessScreen.submit(model)
        open.yield()
        await GuessScreen.finished(guessing)
        let stored = try await GuessScreen.store(at: url).recentSearches()
        #expect(stored.map(\.query) == ["Peabody", "Zoëlla", "lead"])
        // REQ-USR-1: each has the second it was submitted in, the late one too.
        #expect(stored.allSatisfy { $0.usedAt.hasSuffix(".000Z") })
        #expect(stored.map(\.usedAt) == stored.map(\.usedAt).sorted(by: >))
        #expect(Set(stored.map(\.usedAt)).count == stored.count)
    }

    @Test
    internal func `D-276 a query answered late is listed where it was submitted`()
        async throws
    {
        let url = GuessScreen.newFile()
        defer { GuessScreen.remove(url) }
        let (model, open) = await Self.started(at: url, apple: "zoʊˈɛlə")
        model.query = "lead"
        await GuessScreen.submit(model)
        model.query = "Zoëlla"
        let guessing = Task { await model.submit() }
        await GuessScreen.until { model.content == .guessing(didYouMean: []) && model.isGuessing }
        // No answer yet: the query is in no list (D-253).
        #expect(Self.recents(model) == ["lead"])
        for later in ["Peabody", "Worcester"] {
            model.query = later
            await GuessScreen.submit(model)
        }
        #expect(Self.recents(model) == ["Worcester", "Peabody", "lead"])
        open.yield()
        await GuessScreen.finished(guessing)
        // The order of submission: after *lead*, before the two submitted while it waited.
        #expect(Self.recents(model) == ["Worcester", "Peabody", "Zoëlla", "lead"])
        let store = try GuessScreen.store(at: url)
        #expect(
            try await store.recentSearches().map(\.query)
                == ["Worcester", "Peabody", "Zoëlla", "lead"])
        // A search deleted from the list meanwhile does not come back with the reordering.
        model.query = "Zoëlle"
        let again = Task { await model.submit() }
        await GuessScreen.until { model.content == .guessing(didYouMean: []) && model.isGuessing }
        model.query = "tomato"
        await GuessScreen.submit(model)
        let tomato = try #require(model.userData.recentSearches.first)
        await model.userData.delete(tomato)
        open.yield()
        await GuessScreen.finished(again)
        #expect(Self.recents(model) == ["Zoëlle", "Worcester", "Peabody", "Zoëlla", "lead"])
    }
}
