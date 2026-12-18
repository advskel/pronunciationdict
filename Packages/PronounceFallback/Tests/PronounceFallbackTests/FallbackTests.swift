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
        #expect(Fallback.onPhone().engines.map(\.source) == [FallbackConstants.smallModelSource])
    }
}
