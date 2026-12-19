import PronounceFallback
import PronounceKit
import PronounceStore
import Testing

@testable import PronounceFlow

/// Tests of Apple's on-phone model on the screen's state (`07` §4, `06` §4, §8), below the
/// screen (D-59), with stand-ins for both models.
@MainActor
@Suite(.timeLimit(.minutes(1)))
internal struct SearchModelAppleTests {
    /// The pause of P-SRCH-1.
    private static let pause = Duration.milliseconds(100)

    @Test
    internal func `REQ-UITEST-5 Apple's on-phone model's answer joins the small model's guess`()
        async throws
    {
        let url = GuessScreen.newFile()
        defer { GuessScreen.remove(url) }
        let apple = AppleModelEngine(
            model: StandInAppleModel(AppleModelAnswer(ipa: "ˈzɪkvɔɹt", kind: .word)))
        let small = GuessScreen.smallModel(log: WordLog())
        let model = await GuessScreen.started(at: url, engines: [small, apple])
        model.query = "Zxqvort"
        await GuessScreen.submit(model)
        #expect(GuessScreen.shown(model) == [["ˈzikˌvɔɹt", "ˈzɪkvɔɹt"]])
        let lines = GuessScreen.cards(model).first?.pronunciations.map(DisplayTexts.sourceLine(of:))
        #expect(lines == ["Small on-phone model", "Apple Intelligence"])
        #expect(!model.isGuessing)
        let store = try #require(UserStore.open(url: url))
        #expect(try await store.savedAnswer(key: "zxqvort")?.engines == "small-model,apple-model")
    }

    @Test
    internal func `REQ-FB-6 the same answer is one line naming both engines, P-CONF-7`()
        async throws
    {
        let url = GuessScreen.newFile()
        defer { GuessScreen.remove(url) }
        let apple = AppleModelEngine(
            model: StandInAppleModel(
                AppleModelAnswer(ipa: "ˈzikvɔɹt", kind: .place, context: "Zxqvort, Ohio")))
        let model = await GuessScreen.started(
            at: url, engines: [GuessScreen.smallModel(log: WordLog()), apple])
        model.query = "Zxqvort"
        await GuessScreen.submit(model)
        let card = try #require(GuessScreen.cards(model).first)
        // D-268: Apple's kind and context; the small model's text, first by P-FB-3.
        #expect(card.kinds == [.place])
        #expect(card.context == "Zxqvort, Ohio")
        #expect(card.pronunciations.map(\.ipa) == ["ˈzikˌvɔɹt"])
        let pronunciation = try #require(card.pronunciations.first)
        // D-267: both engines, in P-FB-3's order.
        #expect(
            DisplayTexts.sourceLine(of: pronunciation) == "Small on-phone model, Apple Intelligence"
        )
        #expect(card.entries.first?.pronunciations.first?.confidence == 0.80)
    }

    @Test
    internal func `REQ-FB-6 the small model's card shows at once, and Apple's answer joins it`()
        async
    {
        let url = GuessScreen.newFile()
        defer { GuessScreen.remove(url) }
        let (gate, open) = AsyncStream<Void>.makeStream()
        let apple = GuessEngine(AppleModelEngine.code.rawValue, ipa: "blɔɹv", gate: gate)
        let model = await GuessScreen.started(
            at: url, engines: [GuessScreen.smallModel(log: WordLog()), apple])
        model.query = "blorf"
        let submitting = Task { await model.submit() }
        await GuessScreen.until { GuessScreen.shown(model) == [["blɔɹf"]] && model.isGuessing }
        open.yield()
        await GuessScreen.finished(submitting)
        #expect(GuessScreen.shown(model) == [["blɔɹf", "blɔɹv"]])
        #expect(!model.isGuessing)
    }

    @Test
    internal func `REQ-FB-6 an answer from Apple first stays after the small model's`() async {
        let url = GuessScreen.newFile()
        defer { GuessScreen.remove(url) }
        let (gate, open) = AsyncStream<Void>.makeStream()
        let small = GuessEngine(SmallModelEngine.code.rawValue, ipa: "blɔɹf", gate: gate)
        let apple = GuessEngine(AppleModelEngine.code.rawValue, ipa: "blɔɹv")
        let model = await GuessScreen.started(at: url, engines: [small, apple])
        model.query = "blorf"
        let submitting = Task { await model.submit() }
        await GuessScreen.until { GuessScreen.shown(model) == [["blɔɹv"]] }
        open.yield()
        await GuessScreen.finished(submitting)
        #expect(GuessScreen.shown(model) == [["blɔɹf", "blɔɹv"]])
    }

    @Test
    internal func `D-269 the mark shows alone while only Apple's model can answer`() async {
        let url = GuessScreen.newFile()
        defer { GuessScreen.remove(url) }
        let (gate, open) = AsyncStream<Void>.makeStream()
        let apple = GuessEngine(AppleModelEngine.code.rawValue, ipa: "zoʊˈɛlə", gate: gate)
        let model = await GuessScreen.started(
            at: url, engines: [GuessScreen.smallModel(log: WordLog()), apple])
        model.query = "Zoëlla"
        let submitting = Task { await model.submit() }
        await GuessScreen.until { model.content == .guessing(didYouMean: []) && model.isGuessing }
        open.yield()
        await GuessScreen.finished(submitting)
        #expect(GuessScreen.shown(model) == [["zoʊˈɛlə"]])
        #expect(!model.isGuessing)
    }

    @Test
    internal func `D-270 a late answer after the user moved on is saved, the screen unchanged`()
        async throws
    {
        let url = GuessScreen.newFile()
        defer { GuessScreen.remove(url) }
        let (gate, open) = AsyncStream<Void>.makeStream()
        let apple = GuessEngine(AppleModelEngine.code.rawValue, ipa: "blɔɹv", gate: gate)
        let model = await GuessScreen.started(
            at: url, engines: [GuessScreen.smallModel(log: WordLog()), apple])
        model.query = "blorf"
        let submitting = Task { await model.submit() }
        await GuessScreen.until { GuessScreen.shown(model) == [["blɔɹf"]] }
        model.query = "blorfs"
        #expect(!model.isGuessing)
        open.yield()
        await GuessScreen.finished(submitting)
        // REQ-FB-8: the result is gone, so the screen keeps what it showed.
        #expect(GuessScreen.shown(model) == [["blɔɹf"]])
        #expect(!model.isGuessing)
        let store = try #require(UserStore.open(url: url))
        #expect(try await store.savedAnswer(key: "blorf")?.engines == "small-model,apple-model")
    }

    @Test
    internal func `D-269 the mark shows while a saved guess is asked again`() async {
        let url = GuessScreen.newFile()
        defer { GuessScreen.remove(url) }
        let small = GuessScreen.smallModel(log: WordLog())
        let before = await GuessScreen.started(at: url, engines: [small])
        before.query = "blorf"
        await GuessScreen.submit(before)
        let (gate, open) = AsyncStream<Void>.makeStream()
        let apple = GuessEngine(AppleModelEngine.code.rawValue, ipa: "blɔɹv", gate: gate)
        let model = await GuessScreen.started(at: url, engines: [small, apple])
        model.query = "blorf"
        await GuessScreen.submit(model)
        await GuessScreen.until { model.isGuessing }
        #expect(GuessScreen.shown(model) == [["blɔɹf"]])
        open.yield()
        await GuessScreen.finished(model.refreshing)
        #expect(GuessScreen.shown(model) == [["blɔɹf", "blɔɹv"]])
        #expect(!model.isGuessing)
    }

    @Test
    internal func `REQ-FB-11 Apple's model warms up as typing starts in an empty field`() async {
        let url = GuessScreen.newFile()
        defer { GuessScreen.remove(url) }
        let stand = StandInAppleModel(AppleModelAnswer(ipa: "ˈzikvɔɹt", kind: .word))
        let model = await GuessScreen.started(
            at: url,
            engines: [GuessScreen.smallModel(log: WordLog()), AppleModelEngine(model: stand)])
        model.query = "Z"
        await GuessScreen.until { stand.prewarms == 1 }
        model.query = "Zx"
        model.query = "Zxq"
        model.query = ""
        model.query = "Q"
        await GuessScreen.until { stand.prewarms == 2 }
        await GuessScreen.settle()
        #expect(stand.prewarms == 2)
    }

    @Test
    internal func `D-269 the mark goes when the field holds no letter or digit`() async {
        let url = GuessScreen.newFile()
        defer { GuessScreen.remove(url) }
        let (gate, open) = AsyncStream<Void>.makeStream()
        let apple = GuessEngine(AppleModelEngine.code.rawValue, ipa: "zoʊˈɛlə", gate: gate)
        let clock = ManualClock()
        let model = await GuessScreen.started(
            at: url, engines: [GuessScreen.smallModel(log: WordLog()), apple], clock: clock)
        model.query = "Zoëlla"
        let submitting = Task { await model.submit() }
        await GuessScreen.until { model.content == .guessing(didYouMean: []) && model.isGuessing }
        // R3-28: the guess's updates are stale from here on, and such a text has no
        // suggestions to replace the mark with, so the pause alone takes it down.
        model.query = "-"
        #expect(!model.isGuessing)
        await clock.waitForSleeper()
        clock.advance(by: Self.pause)
        await GuessScreen.finished(model.suggesting)
        #expect(model.content == .suggestions([]))
        open.yield()
        await GuessScreen.finished(submitting)
        #expect(model.content == .suggestions([]))
        #expect(!model.isGuessing)
    }
}
