import PronounceFallback
import PronounceKit
import Synchronization

/// An engine that gives one reply after a test opens its gate, recording each attempt.
internal final class GatedEngine: FallbackEngine {
    /// The engine's source code.
    internal let source: SourceCode

    /// The engine's confidence alone.
    internal let confidence = 0.3

    /// The engine's time limit.
    internal let timeLimit: Duration?

    /// The reply.
    private let answer: EngineReply

    /// What the engine waits for before it replies.
    private let gate: AsyncStream<Void>

    /// The first attempt that waits for the gate.
    private let gatedFrom: Int

    /// The reply when a wait for the gate is cut short by a cancelled ask.
    private let cutShortReply: EngineReply

    /// Whether a cancelled ask cuts the wait for the gate short.
    private let heedsCancellation: Bool

    /// How many waits for the gate a cancelled ask cut short.
    private let cutShort = Mutex(0)

    /// The attempts asked, in order.
    private let asked = Mutex<[Int]>([])

    /// Tells those waiting that an attempt was asked or a reply was given.
    private let events: (stream: AsyncStream<Void>, continuation: AsyncStream<Void>.Continuation)

    /// The replies given.
    private let given = Mutex(0)

    /// The queries asked, in order.
    private let queried = Mutex<[String]>([])

    /// The queries asked, in order.
    internal var queries: [String] { queried.withLock { $0 } }

    /// The attempts asked, in order.
    internal var attempts: [Int] { asked.withLock { $0 } }

    /// How many waits for the gate a cancelled ask cut short.
    internal var cutShortCount: Int { cutShort.withLock { $0 } }

    /// How many replies were given after the gate opened or without waiting.
    internal var givenCount: Int { given.withLock { $0 } }

    /// Makes an engine.
    ///
    /// - Parameters:
    ///   - code: Its source code.
    ///   - reply: Its reply.
    ///   - gate: What it waits for before replying.
    ///   - limit: Its time limit, if any.
    ///   - gatesFrom: The first attempt that waits for the gate.
    ///   - cutShortReply: Its reply when a cancelled ask cuts a wait short.
    ///   - heedsCancellation: Whether a cancelled ask cuts a wait short; when false the engine
    ///     waits for the gate whatever happens.
    internal init(
        _ code: String,
        reply: EngineReply,
        gate: AsyncStream<Void>,
        limit: Duration?,
        gatesFrom: Int,
        cutShortReply: EngineReply,
        heedsCancellation: Bool
    ) {
        source = SourceCode(rawValue: code)
        answer = reply
        self.gate = gate
        timeLimit = limit
        gatedFrom = gatesFrom
        self.cutShortReply = cutShortReply
        self.heedsCancellation = heedsCancellation
        events = AsyncStream.makeStream()
    }

    /// Makes an engine that a cancelled ask cuts short, with nothing for a reply then.
    ///
    /// - Parameters:
    ///   - code: Its source code.
    ///   - reply: Its reply.
    ///   - gate: What it waits for before replying.
    ///   - limit: Its time limit, if any.
    ///   - gatesFrom: The first attempt that waits for the gate.
    internal convenience init(
        _ code: String,
        reply: EngineReply,
        gate: AsyncStream<Void>,
        limit: Duration?,
        gatesFrom: Int
    ) {
        self.init(
            code,
            reply: reply,
            gate: gate,
            limit: limit,
            gatesFrom: gatesFrom,
            cutShortReply: .nothing,
            heedsCancellation: true
        )
    }

    /// Nothing to load.
    internal func prewarm() {
        // Nothing: a stand-in has nothing to load.
    }

    /// Whether the engine is available.
    ///
    /// - Returns: True.
    internal func isAvailable() -> Bool {
        true
    }

    /// The reply, once the gate opens for a gated attempt; the cut-short reply when cancelled
    /// first.
    ///
    /// - Parameters:
    ///   - query: The query, which is logged.
    ///   - attempt: The attempt, which is logged.
    /// - Returns: The reply.
    internal func reply(to query: String, attempt: Int) async -> EngineReply {
        asked.withLock { $0.append(attempt) }
        queried.withLock { $0.append(query) }
        events.continuation.yield()
        if attempt >= gatedFrom {
            guard await gateOpened() else {
                cutShort.withLock { $0 += 1 }
                events.continuation.yield()
                return cutShortReply
            }
        }
        given.withLock { $0 += 1 }
        events.continuation.yield()
        return answer
    }

    /// Waits for the gate.
    ///
    /// - Returns: True when the gate opened; false when a cancelled ask cut the wait short.
    private func gateOpened() async -> Bool {
        guard heedsCancellation else {
            // A task of its own is not cancelled with the ask.
            return await Task { [gate] in
                for await _ in gate {
                    return true
                }
                return false
            }
            .value
        }
        for await _ in gate {
            return true
        }
        return false
    }

    /// Waits until the engine has been asked a number of times.
    ///
    /// - Parameter times: How many.
    internal func asked(times: Int) async {
        for await _ in events.stream where attempts.count >= times {
            return
        }
    }

    /// Waits until the engine has given a reply.
    internal func finished() async {
        for await _ in events.stream where given.withLock({ $0 }) > 0 {
            return
        }
    }

    /// Waits until a cancelled ask has cut a wait for the gate short.
    internal func cutShortSeen() async {
        for await _ in events.stream where cutShortCount > 0 {
            return
        }
    }

    /// Lets the stand-in go when the test does.
    deinit {
        events.continuation.finish()
    }
}
