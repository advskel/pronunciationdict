import PronounceFallback
import PronounceKit
import Synchronization

/// An engine whose replies a test sets, recording what it is asked.
internal final class StubEngine: FallbackEngine {
    /// The confidence of an engine made without one.
    private static let usualConfidence = 0.3

    /// The engine's source code.
    internal let source: SourceCode

    /// The engine's confidence alone.
    internal let confidence: Double

    /// No time limit.
    internal let timeLimit: Duration? = nil

    /// Whether the engine is available.
    private let available: Bool

    /// The replies still to give, in order; the last is given again once the others are used.
    private let replies: Mutex<[EngineReply]>

    /// The queries asked, in order.
    private let asked = Mutex<[String]>([])

    /// The attempts asked, in order.
    private let attemptLog = Mutex<[Int]>([])

    /// The attempts asked, in order.
    internal var attempts: [Int] { attemptLog.withLock { $0 } }

    /// The queries asked, in order.
    internal var queries: [String] { asked.withLock { $0 } }

    /// How many warm-ups the engine was asked for.
    private let warmUps = Mutex(0)

    /// How many warm-ups the engine was asked for.
    internal var prewarms: Int { warmUps.withLock { $0 } }

    /// Makes an engine.
    ///
    /// - Parameters:
    ///   - code: Its source code.
    ///   - confidence: Its confidence alone.
    ///   - available: Whether it is available.
    ///   - replies: Its replies, in order.
    internal init(_ code: String, confidence: Double, available: Bool, replies: [EngineReply]) {
        source = SourceCode(rawValue: code)
        self.confidence = confidence
        self.available = available
        self.replies = Mutex(replies)
    }

    /// Makes an available engine with the usual confidence.
    ///
    /// - Parameters:
    ///   - code: Its source code.
    ///   - replies: Its replies, in order.
    internal convenience init(_ code: String, replies: [EngineReply]) {
        self.init(code, confidence: Self.usualConfidence, available: true, replies: replies)
    }

    /// Counts a warm-up.
    internal func prewarm() {
        warmUps.withLock { $0 += 1 }
    }

    /// Whether the engine is available.
    ///
    /// - Returns: As the test set it.
    internal func isAvailable() -> Bool {
        available
    }

    /// The next reply.
    ///
    /// - Parameter query: The query.
    /// - Returns: The reply.
    internal func reply(to query: String) -> EngineReply {
        asked.withLock { $0.append(query) }
        return replies.withLock { replies in
            replies.count > 1 ? replies.removeFirst() : replies.first ?? .nothing
        }
    }

    /// The next reply, the same way on every attempt.
    ///
    /// - Parameters:
    ///   - query: The query.
    ///   - attempt: The attempt, which is logged.
    /// - Returns: The reply.
    internal func reply(to query: String, attempt: Int) -> EngineReply {
        attemptLog.withLock { $0.append(attempt) }
        return reply(to: query)
    }

    /// Lets the stand-in go when the test does.
    deinit {
        // Nothing to release.
    }
}
