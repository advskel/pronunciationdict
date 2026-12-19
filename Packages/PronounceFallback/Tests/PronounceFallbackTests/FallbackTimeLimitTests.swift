import PronounceKit
import Testing

@testable import PronounceFallback

/// Tests of an engine's time limit in the engines' runner (`07` §4, P-FB-2, D-266).
///
/// No test waits on real time; the time limit turns a wait that never ends into a failure
/// (REQ-DEV-5, R3-27).
@Suite(.timeLimit(.minutes(1)))
internal struct FallbackTimeLimitTests {
    /// How many turns a test gives other tasks to show that nothing more happens.
    private static let settleTurns = 10_000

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
    internal func `D-266 when the time is up the answer is nothing, the engine not waited for`()
        async
    {
        // R3-27: the engine goes on whatever happens, so only the time limit's own empty
        // result can end the ask.
        let (gate, open) = AsyncStream<Void>.makeStream()
        let engine = GatedEngine(
            "deaf",
            reply: Self.reply(),
            gate: gate,
            limit: .seconds(5),
            gatesFrom: 0,
            cutShortReply: .nothing,
            heedsCancellation: false
        )
        let fallback = Fallback(engines: [engine]) { _ in
            // The time is up as soon as the engine has been asked.
            await engine.asked(times: 1)
        }
        #expect(await fallback.answers(for: "blorf").isEmpty)
        #expect(engine.givenCount == 0)
        open.yield()
        await engine.finished()
    }

    @Test
    internal func `D-266 when the time is up the ask is cancelled`() async {
        let (gate, open) = AsyncStream<Void>.makeStream()
        let engine = GatedEngine(
            "timed", reply: Self.reply(), gate: gate, limit: .seconds(5), gatesFrom: 0)
        let fallback = Fallback(engines: [engine]) { _ in
            // The time is up as soon as the engine has been asked.
            await engine.asked(times: 1)
        }
        #expect(await fallback.answers(for: "blorf").isEmpty)
        // R3-27: only a cancelled ask cuts the engine's wait short; the gate never opens.
        await engine.cutShortSeen()
        #expect(engine.cutShortCount == 1)
        #expect(engine.givenCount == 0)
        open.finish()
    }

    @Test
    internal func `D-266 no retry starts once the time is up`() async {
        let (gate, open) = AsyncStream<Void>.makeStream()
        let (settled, settle) = AsyncStream<Void>.makeStream()
        // R3-27: the first ask ends invalid when it is cancelled, which would earn a retry
        // (REQ-FB-9) if the time were not up.
        let engine = GatedEngine(
            "timed",
            reply: Self.reply(),
            gate: gate,
            limit: .seconds(5),
            gatesFrom: 0,
            cutShortReply: .invalid,
            heedsCancellation: true
        )
        let fallback = Fallback(engines: [engine]) { _ in
            // The time is up as soon as the engine has been asked.
            await engine.asked(times: 1)
        }
        #expect(await fallback.answers(for: "blorf").isEmpty)
        await engine.cutShortSeen()
        // A retry would be asked right after the cut-short reply: give it every chance.
        Task {
            for _ in 0..<Self.settleTurns {
                await Task.yield()
            }
            settle.yield()
        }
        for await _ in settled {
            break
        }
        #expect(engine.attempts == [0])
        open.finish()
    }

    @Test
    internal func `D-266 an answer within the time limit is kept, and the timer is stopped`() async
    {
        let engine = StubTimedEngine(replies: [Self.reply()])
        let (never, hold) = AsyncStream<Void>.makeStream()
        let (stopped, stop) = AsyncStream<Bool>.makeStream()
        let fallback = Fallback(engines: [engine]) { _ in
            // The time is never up: the wait ends only when the timer is cancelled.
            for await _ in never {
                return
            }
            stop.yield(Task.isCancelled)
            throw CancellationError()
        }
        #expect(await fallback.answers(for: "blorf").count == 1)
        // R3-27: the answer came first, so the timer is cancelled, not left waiting.
        var cancelled: [Bool] = []
        for await value in stopped {
            cancelled.append(value)
            break
        }
        #expect(cancelled == [true])
        hold.finish()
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
}
