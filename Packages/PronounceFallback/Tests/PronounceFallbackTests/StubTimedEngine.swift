import PronounceKit

@testable import PronounceFallback

/// An engine with Apple's time limit whose replies come at once.
internal struct StubTimedEngine: FallbackEngine {
    /// The engine's source code.
    internal let source = SourceCode(rawValue: "timed")

    /// The engine's confidence alone.
    internal let confidence = 0.3

    /// The engine's time limit.
    internal let timeLimit: Duration? = .seconds(FallbackConstants.appleModelSeconds)

    /// The reply.
    private let replies: [EngineReply]

    /// Makes an engine.
    ///
    /// - Parameter replies: Its replies; only the first is given.
    internal init(replies: [EngineReply]) {
        self.replies = replies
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

    /// The first reply, on every attempt.
    ///
    /// - Returns: The reply.
    internal func reply(to _: String, attempt _: Int) -> EngineReply {
        replies.first ?? .nothing
    }
}
