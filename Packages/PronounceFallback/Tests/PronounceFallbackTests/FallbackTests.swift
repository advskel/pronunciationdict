import PronounceKit
import Testing

@testable import PronounceFallback

/// Tests of the engines' runner (`07` §4).
///
/// No test waits on real time; the time limit turns a wait that never ends into a failure
/// (REQ-DEV-5, R3-27).
@Suite(.timeLimit(.minutes(1)))
internal struct FallbackTests {
    /// An answer of one record.
    ///
    /// - Parameters:
    ///   - spelling: Its spelling.
    ///   - ipa: Its pronunciation.
    /// - Returns: The reply.
    private static func reply(_ spelling: String = "blorf", _ ipa: String = "blɔɹf")
        -> EngineReply
    {
        // swiftlint:disable:next force_try - a fixed valid record
        .records([try! Record(spelling: spelling, kind: .word, pronunciations: [.init(ipa: ipa)])])
    }

    @Test
    internal func `REQ-FB-1 an engine's answer is checked and kept`() async {
        let engine = StubEngine("one", confidence: 0.25, available: true, replies: [Self.reply()])
        let answers = await Fallback(engines: [engine]).answers(for: " blorf ")
        #expect(answers.map(\.source.rawValue) == ["one"])
        #expect(answers.first?.confidence == 0.25)
        #expect(engine.queries == ["blorf"])
    }

    @Test(arguments: [EngineReply.nothing, .records([])])
    internal func `REQ-FB-1 nothing, or an answer that fails 08 section 1 twice, is nothing`(
        _ reply: EngineReply
    ) async {
        let engine = StubEngine("one", replies: [reply])
        #expect(await Fallback(engines: [engine]).answers(for: "blorf").isEmpty)
    }

    @Test
    internal func `REQ-FB-9 an invalid answer is asked once more, never twice`() async {
        let twice = StubEngine("one", replies: [.invalid, Self.reply()])
        #expect(await Fallback(engines: [twice]).answers(for: "blorf").count == 1)
        #expect(twice.queries.count == 2)
        #expect(twice.attempts == [0, 1])
        let never = StubEngine("two", replies: [.invalid, .invalid, Self.reply()])
        #expect(await Fallback(engines: [never]).answers(for: "blorf").isEmpty)
        #expect(never.queries.count == 2)
        let otherWord = StubEngine("three", replies: [Self.reply("florb"), Self.reply()])
        #expect(await Fallback(engines: [otherWord]).answers(for: "blorf").count == 1)
        #expect(otherWord.queries.count == 2)
    }

    @Test
    internal func `REQ-FB-1 a nothing is not asked again`() async {
        let engine = StubEngine("one", replies: [.nothing, Self.reply()])
        #expect(await Fallback(engines: [engine]).answers(for: "blorf").isEmpty)
        #expect(engine.queries.count == 1)
    }

    @Test
    internal func `REQ-FB-5 an unavailable engine is skipped silently`() async {
        let off = StubEngine("off", confidence: 0.3, available: false, replies: [Self.reply()])
        let ready = StubEngine("on", replies: [Self.reply()])
        let answers = await Fallback(engines: [off, ready]).answers(for: "blorf")
        #expect(answers.map(\.source.rawValue) == ["on"])
        #expect(off.queries.isEmpty)
    }

    @Test
    internal func `P-FB-3 answers come in the engines' order`() async {
        let first = StubEngine("first", replies: [Self.reply()])
        let second = StubEngine("second", replies: [Self.reply("blorf", "blɔɹv")])
        let fallback = Fallback(engines: [first, second])
        let answers = await fallback.answers(for: "blorf")
        #expect(answers.map(\.source.rawValue) == ["first", "second"])
        // R3-27: in the engines' order whatever order the answers arrived in.
        let ordered = fallback.ordered(answers.reversed())
        #expect(ordered.map(\.source.rawValue) == ["first", "second"])
    }

    @Test
    internal func `REQ-SAVE-2 engines that were asked before are not asked`() async {
        let first = StubEngine("first", replies: [Self.reply()])
        let second = StubEngine("second", replies: [Self.reply()])
        let fallback = Fallback(engines: [first, second])
        let skipped: Set = [SourceCode(rawValue: "first")]
        #expect(await fallback.answers(for: "blorf", skipping: skipped).count == 1)
        #expect(first.queries.isEmpty)
        #expect(await fallback.hasNewEngine(besides: skipped))
        let both: Set = [SourceCode(rawValue: "first"), SourceCode(rawValue: "second")]
        #expect(await fallback.hasNewEngine(besides: both) == false)
    }

    @Test
    internal func `REQ-SAVE-2 an engine not asked before counts only when it is available now`()
        async
    {
        let asked = StubEngine("asked", replies: [Self.reply()])
        let off = StubEngine("off", confidence: 0.3, available: false, replies: [Self.reply()])
        let before: Set = [SourceCode(rawValue: "asked")]
        // R3-27: an engine that is still unavailable is no reason to ask again.
        #expect(await Fallback(engines: [asked, off]).hasNewEngine(besides: before) == false)
        let ready = StubEngine("on", replies: [Self.reply()])
        #expect(await Fallback(engines: [asked, off, ready]).hasNewEngine(besides: before))
    }

    @Test
    internal func `D-284 every engine that was available is told of, with its answer or none`()
        async
    {
        let answering = StubEngine("answering", replies: [Self.reply()])
        let silent = StubEngine("silent", replies: [.nothing])
        let off = StubEngine("off", confidence: 0.3, available: false, replies: [Self.reply()])
        var asks: [String: EngineAsk] = [:]
        for await ask in Fallback(engines: [answering, silent, off]).askStream(for: "blorf") {
            asks[ask.source.rawValue] = ask
        }
        // The engine that gave nothing was asked; the unavailable one was not.
        #expect(asks.keys.sorted() == ["answering", "silent"])
        #expect(asks["answering"]?.answer?.records.count == 1)
        #expect(asks["silent"] == EngineAsk(source: SourceCode(rawValue: "silent"), answer: nil))
        #expect(off.queries.isEmpty)
    }

    @Test
    internal func `P-FB-1 a query of 64 characters is asked, a longer one is given to no engine`()
        async
    {
        let longest = FallbackConstants.longestQuery
        #expect(longest == 64)
        #expect(Fallback.longestQuery == longest)
        let engine = StubEngine("one", replies: [.nothing])
        let fallback = Fallback(engines: [engine])
        let full = String(repeating: "a", count: longest)
        _ = await fallback.answers(for: full)
        #expect(engine.queries == [full])
        // Characters as a reader sees them: a letter with a combining accent counts once
        // (R3-23), so 64 of them, 128 code points, are still asked.
        let accented = String(repeating: "e\u{301}", count: longest)
        #expect(accented.unicodeScalars.count == longest + longest)
        _ = await fallback.answers(for: accented)
        #expect(engine.queries == [full, accented])
        #expect(await fallback.answers(for: full + "a").isEmpty)
        #expect(await fallback.answers(for: accented + "e\u{301}").isEmpty)
        #expect(await fallback.answers(for: "   ").isEmpty)
        #expect(engine.queries == [full, accented])
    }

    @Test
    internal func `P-CONF-8 an engine's confidence, the lowest for one no longer shipped`() {
        let engine = StubEngine("apple", confidence: 0.3, available: true, replies: [])
        let fallback = Fallback(engines: [engine])
        #expect(fallback.confidence(of: SourceCode(rawValue: "apple")) == 0.3)
        #expect(fallback.confidence(of: SourceCode(rawValue: "gone")) == 0.10)
        #expect(
            Fallback.onPhone(includingAppleModel: false).engines.map(\.source)
                == [FallbackConstants.smallModelSource])
    }

    @Test
    internal func `P-FB-8 the engines' source codes are small-model and apple-model`() {
        // The codes are stored on the phone with the answers, so they never change (D-284).
        #expect(SmallModelEngine.code.rawValue == "small-model")
        #expect(AppleModelEngine.code.rawValue == "apple-model")
    }

    @Test
    internal func `P-FB-4 a Debug build adds Apple's on-phone model after the small model`() {
        let engines = Fallback.onPhone(includingAppleModel: true).engines
        #expect(engines.map(\.source) == [SmallModelEngine.code, AppleModelEngine.code])
        #expect(engines.map(\.timeLimit) == [nil, .seconds(10)])
    }

    @Test
    internal func `REQ-FB-6 answers come as each engine finishes, then in P-FB-3's order`() async {
        let (gate, open) = AsyncStream<Void>.makeStream()
        let slow = GatedEngine("slow", reply: Self.reply(), gate: gate, limit: nil, gatesFrom: 0)
        let fast = StubEngine("fast", replies: [Self.reply("blorf", "blɔɹv")])
        let fallback = Fallback(engines: [slow, fast])
        var arrived: [String] = []
        for await ask in fallback.askStream(for: "blorf") {
            arrived.append(ask.source.rawValue)
            open.yield()
        }
        #expect(arrived == ["fast", "slow"])
        #expect(await fallback.answers(for: "blorf").map(\.source.rawValue) == ["slow", "fast"])
    }

    @Test
    internal func `D-270 an ask goes on when the answers are no longer read`() async {
        let (gate, open) = AsyncStream<Void>.makeStream()
        let engine = GatedEngine("late", reply: Self.reply(), gate: gate, limit: nil, gatesFrom: 0)
        _ = Fallback(engines: [engine]).askStream(for: "blorf")
        open.yield()
        await engine.finished()
        #expect(engine.attempts == [0])
        #expect(engine.queries == ["blorf"])
    }

    @Test
    internal func `REQ-FB-11 a warm-up reaches every engine, available or not`() async {
        let available = StubEngine("one", replies: [Self.reply()])
        let unavailable = StubEngine("two", confidence: 0.3, available: false, replies: [.nothing])
        await Fallback(engines: [available, unavailable]).prewarm()
        #expect([available.prewarms, unavailable.prewarms] == [1, 1])
        #expect(available.queries.isEmpty)
    }
}
