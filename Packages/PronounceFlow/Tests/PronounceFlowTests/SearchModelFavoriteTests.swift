import Foundation
import PronounceFallback
import PronounceKit
import PronounceStore
import Testing

@testable import PronounceFlow

/// Tests of a favorite made of a guess whose card is then replaced (REQ-UI-14, REQ-USR-2,
/// D-280), below the screen (D-59), with stand-in engines.
@MainActor
@Suite(.timeLimit(.minutes(1)))
internal struct SearchModelFavoriteTests {
    /// A model whose first engine answers *blorf* at once, as a word, and whose second, in
    /// Apple's model's place, answers when the test lets it, as a place with a context.
    ///
    /// - Parameter url: The data's file.
    /// - Returns: The model, and what lets the second answer go.
    private static func started(at url: URL) async
        -> (SearchModel, AsyncStream<Void>.Continuation)
    {
        let (gate, open) = AsyncStream<Void>.makeStream()
        let first = ProbeEngine(SmallModelEngine.code.rawValue, ipa: "blɔɹf")
        let apple = ProbeEngine(
            AppleModelEngine.code.rawValue,
            ipa: "blɔɹv",
            kind: .place,
            context: "Blorf, Ohio",
            replyGate: gate,
            availabilityGate: nil
        )
        let model = await GuessScreen.started(at: url, engines: [first, apple])
        return (model, open)
    }

    /// The favorites' keys a model's data lists.
    ///
    /// - Parameter model: The model.
    /// - Returns: Each favorite's kind and context.
    private static func favorites(_ model: SearchModel) -> [String] {
        model.userData.favorites.map { "\($0.key.kind): \($0.key.context)" }
    }

    @Test
    internal func `D-280 a favorite of a guess follows the card a later answer replaces it with`()
        async throws
    {
        let url = GuessScreen.newFile()
        defer { GuessScreen.remove(url) }
        let (model, open) = await Self.started(at: url)
        model.query = "blorf"
        let submitting = Task { await model.submit() }
        await GuessScreen.until { GuessScreen.shown(model) == [["blɔɹf"]] && model.isGuessing }
        let early = try #require(GuessScreen.cards(model).first)
        #expect(early.kinds == [.word])
        await model.userData.toggleFavorite(early)
        #expect(Self.favorites(model) == ["word: "])
        open.yield()
        await GuessScreen.finished(submitting)
        // Apple's answer makes the card a place with a context: another favorite key.
        let late = try #require(GuessScreen.cards(model).first)
        #expect(late.kinds == [.place])
        #expect(late.pronunciations.map(\.ipa) == ["blɔɹf", "blɔɹv"])
        // R3-31: the star stays on, on one favorite, which holds the new card's copy.
        #expect(model.userData.isFavorite(late))
        #expect(Self.favorites(model) == ["place: Blorf, Ohio"])
        let stored = try await GuessScreen.store(at: url).favorites()
        #expect(stored.map(\.context) == ["Blorf, Ohio"])
        #expect(stored.map(\.kind) == [.place])
        let copy = try EntryCopy.entries(from: try #require(stored.first).entries)
        #expect(copy == late.entries)
    }

    @Test
    internal func `D-280 the star does not go off while the favorite follows its card`()
        async throws
    {
        let url = GuessScreen.newFile()
        defer { GuessScreen.remove(url) }
        let (model, open) = await Self.started(at: url)
        model.query = "blorf"
        let submitting = Task { await model.submit() }
        await GuessScreen.until { GuessScreen.shown(model) == [["blɔɹf"]] && model.isGuessing }
        await model.userData.toggleFavorite(try #require(GuessScreen.cards(model).first))
        open.yield()
        // At every turn until the submit ends, the card on screen is a favorite.
        let ended = ChangeCount()
        Task {
            await submitting.value
            ended.add()
        }
        var starless = 0
        await TestWait.until("the submit ends") {
            if let card = GuessScreen.cards(model).first, !model.userData.isFavorite(card) {
                starless += 1
            }
            return !ended.isEmpty
        }
        #expect(starless == 0)
        #expect(GuessScreen.cards(model).first?.kinds == [.place])
    }

    @Test
    internal func `D-280 a card that is no favorite makes none when it is replaced`() async throws {
        let url = GuessScreen.newFile()
        defer { GuessScreen.remove(url) }
        let (model, open) = await Self.started(at: url)
        model.query = "blorf"
        let submitting = Task { await model.submit() }
        await GuessScreen.until { GuessScreen.shown(model) == [["blɔɹf"]] && model.isGuessing }
        open.yield()
        await GuessScreen.finished(submitting)
        #expect(GuessScreen.cards(model).first?.kinds == [.place])
        #expect(model.userData.favorites.isEmpty)
        #expect(try await GuessScreen.store(at: url).favorites().isEmpty)
    }

    @Test
    internal func `D-280 a favorite of a saved guess follows the card a background ask gives`()
        async throws
    {
        let url = GuessScreen.newFile()
        defer { GuessScreen.remove(url) }
        let first = ProbeEngine(SmallModelEngine.code.rawValue, ipa: "blɔɹf")
        let before = await GuessScreen.started(at: url, engines: [first])
        before.query = "blorf"
        await GuessScreen.submit(before)
        let (model, open) = await Self.started(at: url)
        model.query = "blorf"
        await GuessScreen.submit(model)
        await GuessScreen.until { model.isGuessing }
        await model.userData.toggleFavorite(try #require(GuessScreen.cards(model).first))
        #expect(Self.favorites(model) == ["word: "])
        open.yield()
        await GuessScreen.finished(model.refreshing)
        let late = try #require(GuessScreen.cards(model).first)
        #expect(model.userData.isFavorite(late))
        #expect(Self.favorites(model) == ["place: Blorf, Ohio"])
    }
}
