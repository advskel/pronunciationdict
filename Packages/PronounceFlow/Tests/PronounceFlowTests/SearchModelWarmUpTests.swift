import Foundation
import PronounceFallback
import PronounceKit
import PronounceStore
import Testing

@testable import PronounceFlow

/// Tests of when the engines are warmed up and of what runs off the main actor (REQ-FB-11,
/// REQ-ARCH-5, REQ-SAVE-2, REQ-SAVE-3), below the screen (D-59), with stand-in engines.
@MainActor
@Suite(.timeLimit(.minutes(1)))
internal struct SearchModelWarmUpTests {
    /// A fixed time, December 18, 2026, 14:03:22 UTC.
    nonisolated private static let start = Date(timeIntervalSince1970: 1_797_602_602)

    /// Whether the caller runs on the main thread; an asynchronous closure cannot ask itself.
    ///
    /// - Returns: True on the main thread.
    nonisolated private static func isOnMainThread() -> Bool {
        Thread.isMainThread
    }

    @Test
    internal func `REQ-FB-11 a tapped row that fills the empty field warms the engines`() async {
        let url = GuessScreen.newFile()
        defer { GuessScreen.remove(url) }
        let engine = ProbeEngine("first", ipa: "blɔɹf")
        let model = await GuessScreen.started(at: url, engines: [engine])
        // R3-30: each of these fills the empty field, as typing its first letter does.
        await model.submit(suggestion: "Peabody")
        await GuessScreen.finished(model.warming)
        #expect(engine.prewarmCount == 1)
        // The field already holds text: no warm-up.
        await model.submit(suggestion: "Worcester")
        await model.submit(didYouMean: "Peabody")
        await GuessScreen.finished(model.warming)
        #expect(engine.prewarmCount == 1)
        model.query = ""
        await model.submit(recent: RecentSearch(key: "lead", query: "lead", usedAt: ""))
        await GuessScreen.finished(model.warming)
        #expect(engine.prewarmCount == 2)
        model.query = ""
        let favorite = FavoriteItem(
            key: FavoriteKey(spelling: "Peabody", kind: .place, context: "", sound: ""), card: nil)
        await model.submit(favorite: favorite)
        await GuessScreen.finished(model.warming)
        #expect(engine.prewarmCount == 3)
        model.query = ""
        await model.submit(didYouMean: "Worcester")
        await GuessScreen.finished(model.warming)
        #expect(engine.prewarmCount == 4)
        #expect(model.query == "Worcester")
    }

    @Test
    internal func `REQ-ARCH-5 the engines are warmed up off the main actor`() async {
        let url = GuessScreen.newFile()
        defer { GuessScreen.remove(url) }
        let engine = ProbeEngine("first", ipa: "blɔɹf")
        let model = await GuessScreen.started(at: url, engines: [engine])
        model.query = "b"
        await GuessScreen.finished(model.warming)
        #expect(engine.prewarmCount == 1)
        // R3-29: loading a model's weights must not hold the main thread.
        #expect(engine.mainThreadCalls == 0)
    }

    @Test
    internal func `REQ-ARCH-5 the check for a new engine runs off the main actor`() async {
        let url = GuessScreen.newFile()
        defer { GuessScreen.remove(url) }
        let first = ProbeEngine("first", ipa: "blɔɹf")
        let before = await GuessScreen.started(at: url, engines: [first])
        before.query = "blorf"
        await GuessScreen.submit(before)
        let second = ProbeEngine("second", ipa: "blɔɹv")
        let model = await GuessScreen.started(at: url, engines: [first, second])
        model.query = "blorf"
        await GuessScreen.submit(model)
        await GuessScreen.finished(model.refreshing)
        await GuessScreen.finished(model.warming)
        #expect(GuessScreen.shown(model) == [["blɔɹf", "blɔɹv"]])
        // R3-29: REQ-SAVE-2's availability checks and the ask, and step 7's before them.
        #expect(second.checkCount >= 2)
        #expect(first.mainThreadCalls == 0)
        #expect(second.mainThreadCalls == 0)
    }

    @Test
    internal func `REQ-ARCH-5 the sweep of saved answers matches keys off the main actor`()
        async throws
    {
        let url = GuessScreen.newFile()
        defer { GuessScreen.remove(url) }
        let store = try GuessScreen.store(at: url)
        for key in ["peabody", "zxqvort"] {
            try await store.saveAnswer(
                key: key, query: key, records: "[]", engines: "", at: Self.start)
        }
        let data = UserData { UserStore.open(url: url) }
        let guesses = await data.guesses(asking: Fallback(engines: []))
        let onMain = ChangeCount()
        let matched = ChangeCount()
        // R3-29: the full dictionary's keys are matched against up to P-FB-5 saved answers.
        await guesses.sweep { key in
            matched.add()
            if Self.isOnMainThread() {
                onMain.add()
            }
            return key == "peabody"
        }
        #expect(matched.count == 2)
        #expect(onMain.isEmpty)
        #expect(try await store.savedAnswerKeys() == ["zxqvort"])
    }

    @Test
    internal func `REQ-ARCH-5 keeping a search does not read the favorites again`() async throws {
        let url = GuessScreen.newFile()
        defer { GuessScreen.remove(url) }
        let model = await GuessScreen.started(at: url, engines: [])
        model.query = "Peabody"
        await GuessScreen.submit(model)
        let card = try #require(GuessScreen.cards(model).first)
        await model.userData.toggleFavorite(card)
        #expect(model.userData.favorites.count == 1)
        // R3-29: every favorite's copy is decoded when the list is read, and a kept search
        // changes none of them. A row written behind the data's back would show in a list
        // read again.
        try await GuessScreen.store(at: url).addFavorite(
            NewFavorite(
                spelling: "lead", kind: .word, context: "", sound: "", entries: "[]", date: Date()))
        model.query = "lead"
        await GuessScreen.submit(model)
        #expect(model.userData.recentSearches.map(\.query) == ["lead", "Peabody"])
        #expect(model.userData.favorites.map(\.key.spelling) == ["Peabody"])
    }
}
