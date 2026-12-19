import PronounceKit
import Testing

@testable import PronounceFallback

/// Tests of the engines' runner (`07` §4).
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
        let answers = await Fallback(engines: [first, second]).answers(for: "blorf")
        #expect(answers.map(\.source.rawValue) == ["first", "second"])
    }

    @Test
    internal func `REQ-SAVE-2 engines that answered before are not asked`() async {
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
    internal func `P-FB-1 a query longer than 64 characters is given to no engine`() async {
        let engine = StubEngine("one", replies: [Self.reply(String(repeating: "a", count: 65))])
        let fallback = Fallback(engines: [engine])
        #expect(await fallback.answers(for: String(repeating: "a", count: 65)).isEmpty)
        #expect(await fallback.answers(for: "   ").isEmpty)
        #expect(engine.queries.isEmpty)
    }

    @Test
    internal func `P-CONF-8 an engine's confidence, the lowest for one no longer shipped`() {
        let engine = StubEngine("apple", confidence: 0.3, available: true, replies: [])
        let fallback = Fallback(engines: [engine])
        #expect(fallback.confidence(of: SourceCode(rawValue: "apple")) == 0.3)
        #expect(fallback.confidence(of: SourceCode(rawValue: "gone")) == 0.25)
        #expect(
            Fallback.onPhone(includingAppleModel: false).engines.map(\.source)
                == [FallbackConstants.smallModelSource])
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
        for await answer in fallback.answerStream(for: "blorf") {
            arrived.append(answer.source.rawValue)
            open.yield()
        }
        #expect(arrived == ["fast", "slow"])
        #expect(await fallback.answers(for: "blorf").map(\.source.rawValue) == ["slow", "fast"])
    }

    @Test
    internal func `D-270 an ask goes on when the answers are no longer read`() async {
        let (gate, open) = AsyncStream<Void>.makeStream()
        let engine = GatedEngine("late", reply: Self.reply(), gate: gate, limit: nil, gatesFrom: 0)
        _ = Fallback(engines: [engine]).answerStream(for: "blorf")
        open.yield()
        await engine.finished()
        #expect(engine.attempts == [0])
        #expect(engine.queries == ["blorf"])
    }

    @Test
    internal func `D-266 an answer after the time limit is nothing`() async {
        let (gate, _) = AsyncStream<Void>.makeStream()
        let engine = GatedEngine(
            "timed", reply: Self.reply(), gate: gate, limit: .seconds(5), gatesFrom: 0)
        let waited = Waits()
        let fallback = Fallback(engines: [engine]) { duration in
            waited.add(duration)
        }
        #expect(await fallback.answers(for: "blorf").isEmpty)
        #expect(waited.all == [.seconds(5)])
    }

    @Test
    internal func `D-266 an answer within the time limit is kept`() async {
        let engine = StubTimedEngine(replies: [Self.reply()])
        let fallback = Fallback(engines: [engine]) { _ in
            try await Task.sleep(for: .seconds(3_600))
        }
        #expect(await fallback.answers(for: "blorf").count == 1)
    }

    @Test
    internal func `D-266 the retry runs only in the time left`() async {
        let (gate, _) = AsyncStream<Void>.makeStream()
        let (timeUp, endTime) = AsyncStream<Void>.makeStream()
        let engine = GatedEngine(
            "timed", reply: .invalid, gate: gate, limit: .seconds(5), gatesFrom: 1)
        let fallback = Fallback(engines: [engine]) { _ in
            for await _ in timeUp {
                return
            }
        }
        Task {
            await engine.asked(times: 2)
            endTime.yield()
        }
        #expect(await fallback.answers(for: "blorf").isEmpty)
        #expect(engine.attempts == [0, 1])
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
