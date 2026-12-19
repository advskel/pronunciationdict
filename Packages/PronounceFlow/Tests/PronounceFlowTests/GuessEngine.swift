import PronounceFallback
import PronounceKit
import Synchronization

/// An engine that answers every query with one fixed pronunciation, counting how often it is
/// asked.
internal final class GuessEngine: FallbackEngine {
    /// The engine's source code.
    internal let source: SourceCode

    /// The engine's confidence alone.
    internal let confidence = 0.3

    /// No time limit.
    internal let timeLimit: Duration? = nil

    /// The pronunciation it gives.
    private let ipa: String

    /// How often it was asked.
    private let asks = Mutex(0)

    /// A signal each reply waits for, if any.
    private let gate: AsyncStream<Void>?

    /// How often it was asked.
    internal var askCount: Int { asks.withLock { $0 } }

    /// Makes an engine.
    ///
    /// - Parameters:
    ///   - code: Its source code.
    ///   - ipa: The pronunciation it gives, in stored form.
    ///   - gate: A signal each reply waits for, if any.
    internal init(_ code: String, ipa: String, gate: AsyncStream<Void>?) {
        source = SourceCode(rawValue: code)
        self.ipa = ipa
        self.gate = gate
    }

    /// Makes an engine that answers at once.
    ///
    /// - Parameters:
    ///   - code: Its source code.
    ///   - ipa: The pronunciation it gives, in stored form.
    internal convenience init(_ code: String, ipa: String) {
        self.init(code, ipa: ipa, gate: nil)
    }

    /// Nothing to load.
    internal func prewarm() {
        // Nothing: a stand-in has nothing to load.
    }

    /// Always available.
    ///
    /// - Returns: True.
    internal func isAvailable() -> Bool {
        true
    }

    /// The fixed pronunciation, spelled as the query.
    ///
    /// - Parameter query: The query.
    /// - Returns: One record.
    internal func reply(to query: String) async -> EngineReply {
        asks.withLock { $0 += 1 }
        if let gate {
            for await _ in gate {
                break
            }
        }
        guard
            let record = try? Record(
                spelling: query, kind: .word, pronunciations: [RecordPronunciation(ipa: ipa)])
        else {
            return .nothing
        }
        return .records([record])
    }

    /// The next reply, the same way on every attempt.
    ///
    /// - Parameters:
    ///   - query: The query.
    ///   - attempt: The attempt; a retry gives nothing, as the answer would not change.
    /// - Returns: The reply.
    internal func reply(to query: String, attempt: Int) async -> EngineReply {
        guard attempt == 0 else {
            return .nothing
        }
        return await reply(to: query)
    }

    /// Lets the stand-in go when the test does.
    deinit {
        // Nothing to release.
    }
}
