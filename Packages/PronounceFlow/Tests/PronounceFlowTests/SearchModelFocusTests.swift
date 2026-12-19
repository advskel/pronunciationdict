import PronounceFallback
import PronounceKit
import Testing

@testable import PronounceFlow

/// Tests of when VoiceOver moves to a search's answer (REQ-A11Y-1, D-331), below the screen
/// (D-59).
@MainActor
@Suite(.timeLimit(.minutes(1)))
internal struct SearchModelFocusTests {
    /// A model on the fixture dictionary, without engines, started.
    ///
    /// - Returns: The model.
    private static func started() async -> SearchModel {
        let model = SearchModel(clock: FlowClock(ManualClock())) {
            await OpenedDictionary.open(url: FixtureDictionary.url)
        }
        await model.start()
        return model
    }

    @Test
    internal func `REQ-A11Y-1 each submit's answer is counted once, found or not (D-331)`()
        async
    {
        let model = await Self.started()
        #expect(model.answersShown == 0)
        model.query = "Peabody"
        await model.submit()
        #expect(model.answersShown == 1)
        model.query = "blorptastic"
        await model.submit()
        #expect(model.answersShown == 2)
        model.query = "blorptastic"
        await model.submit()
        // D-331: the same answer again is a new submit, so VoiceOver moves to it again.
        #expect(model.answersShown == 3)
    }

    @Test
    internal func `REQ-A11Y-1 typing and the hint move nothing (D-331)`() async {
        let model = await Self.started()
        model.query = "Pea"
        model.query = ""
        #expect(model.answersShown == 0)
    }

    @Test
    internal func `REQ-A11Y-1 a correction is an answer (D-331)`() async {
        let model = await Self.started()
        model.query = "worcseter"
        await model.submit()
        guard case .corrected = model.content else {
            Issue.record("expected a correction, got \(model.content)")
            return
        }
        #expect(model.answersShown == 1)
    }

    @Test
    internal func `REQ-A11Y-1 a guess's second answer changes the card, not the focus (D-331)`()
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
        await GuessScreen.until { GuessScreen.shown(model) == [["blɔɹf"]] }
        #expect(model.answersShown == 1)
        open.yield()
        await GuessScreen.finished(submitting)
        #expect(GuessScreen.shown(model) == [["blɔɹf", "blɔɹv"]])
        #expect(model.answersShown == 1)
    }

    @Test
    internal func `REQ-A11Y-1 the mark alone is no answer; the guess after it is (D-331)`() async {
        let url = GuessScreen.newFile()
        defer { GuessScreen.remove(url) }
        let (gate, open) = AsyncStream<Void>.makeStream()
        let apple = GuessEngine(AppleModelEngine.code.rawValue, ipa: "zoʊˈɛlə", gate: gate)
        let model = await GuessScreen.started(
            at: url, engines: [GuessScreen.smallModel(log: WordLog()), apple])
        model.query = "Zoëlla"
        let submitting = Task { await model.submit() }
        await GuessScreen.until { model.content == .guessing(didYouMean: []) }
        #expect(model.answersShown == 0)
        open.yield()
        await GuessScreen.finished(submitting)
        #expect(model.answersShown == 1)
    }
}
