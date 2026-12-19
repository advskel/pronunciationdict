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

    /// Makes an engine.
    ///
    /// - Parameters:
    ///   - code: Its source code.
    ///   - reply: Its reply.
    ///   - gate: What it waits for before replying.
    ///   - limit: Its time limit, if any.
    ///   - gatesFrom: The first attempt that waits for the gate.
    internal init(
        _ code: String,
        reply: EngineReply,
        gate: AsyncStream<Void>,
        limit: Duration?,
        gatesFrom: Int
    ) {
        source = SourceCode(rawValue: code)
        answer = reply
        self.gate = gate
        timeLimit = limit
        gatedFrom = gatesFrom
        events = AsyncStream.makeStream()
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

    /// The reply, once the gate opens for a gated attempt; nothing when cancelled first.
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
            var opened = false
            for await _ in gate {
                opened = true
                break
            }
            guard opened else {
                return .nothing
            }
        }
        given.withLock { $0 += 1 }
        events.continuation.yield()
        return answer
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

    /// Lets the stand-in go when the test does.
    deinit {
        events.continuation.finish()
    }
}
