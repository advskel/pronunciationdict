import PronounceFallback
import PronounceKit

/// An engine that answers from a table, for the evaluation's tests.
internal struct TableEngine: FallbackEngine {
    /// The engine's code.
    internal let source = SmallModelEngine.code

    /// Its confidence.
    internal let confidence = 0.4

    /// No time limit.
    internal let timeLimit: Duration? = nil

    /// The answer for each query.
    internal let answers: [String: [Record]]

    /// Always available.
    ///
    /// - Returns: True.
    internal func isAvailable() -> Bool { true }

    /// Nothing to warm.
    internal func prewarm() {
        // Nothing to load.
    }

    /// Answers from the table.
    ///
    /// - Parameters:
    ///   - query: The query.
    ///   - attempt: The attempt; a retry gives nothing, as the answer would not change.
    /// - Returns: The records, or nothing.
    internal func reply(to query: String, attempt: Int) -> EngineReply {
        guard attempt == 0 else {
            return .nothing
        }
        return answers[query].map(EngineReply.records) ?? .nothing
    }
}
