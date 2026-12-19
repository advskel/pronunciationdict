import Foundation
import PronounceFallback
import PronounceKit
import Synchronization

/// A stand-in engine a test can make unavailable or silent, whose availability check and reply
/// can each wait for the test, and that counts its calls and those made on the main thread.
internal final class ProbeEngine: FallbackEngine {
    /// What the engine counts and whether it is available.
    private struct State {
        /// Whether the engine can answer now.
        var isAvailable = true

        /// How often it was asked.
        var asks = 0

        /// How often it was told to get ready.
        var prewarms = 0

        /// How often it was asked whether it is available.
        var checks = 0

        /// How many warm-ups and availability checks ran on the main thread.
        var mainThreadCalls = 0
    }

    /// The engine's source code.
    internal let source: SourceCode

    /// The engine's confidence alone.
    internal let confidence = 0.3

    /// No time limit.
    internal let timeLimit: Duration? = nil

    /// The pronunciation it gives, in stored form; nil when it gives nothing.
    private let ipa: String?

    /// The kind of what it answers with.
    private let kind: EntryKind

    /// The context of what it answers with; empty for none.
    private let context: String

    /// A signal each reply waits for, if any.
    private let replyGate: AsyncStream<Void>?

    /// A signal each availability check waits for, if any.
    private let availabilityGate: AsyncStream<Void>?

    /// The counts and the availability, behind a lock.
    private let state = Mutex(State())

    /// How often it was asked.
    internal var askCount: Int { state.withLock { $0.asks } }

    /// How often it was told to get ready.
    internal var prewarmCount: Int { state.withLock { $0.prewarms } }

    /// How often it was asked whether it is available.
    internal var checkCount: Int { state.withLock { $0.checks } }

    /// How many warm-ups and availability checks ran on the main thread.
    internal var mainThreadCalls: Int { state.withLock { $0.mainThreadCalls } }

    /// Makes an engine.
    ///
    /// - Parameters:
    ///   - code: Its source code.
    ///   - ipa: The pronunciation it gives, in stored form; nil when it gives nothing.
    ///   - kind: The kind of what it answers with.
    ///   - context: The context of what it answers with; empty for none.
    ///   - replyGate: A signal each reply waits for, if any.
    ///   - availabilityGate: A signal each availability check waits for, if any.
    internal init(
        _ code: String,
        ipa: String?,
        kind: EntryKind,
        context: String,
        replyGate: AsyncStream<Void>?,
        availabilityGate: AsyncStream<Void>?
    ) {
        source = SourceCode(rawValue: code)
        self.ipa = ipa
        self.kind = kind
        self.context = context
        self.replyGate = replyGate
        self.availabilityGate = availabilityGate
    }

    /// Makes an engine that answers with a word, whose reply and availability check can each
    /// wait for the test.
    ///
    /// - Parameters:
    ///   - code: Its source code.
    ///   - ipa: The pronunciation it gives, in stored form; nil when it gives nothing.
    ///   - replyGate: A signal each reply waits for, if any.
    ///   - availabilityGate: A signal each availability check waits for, if any.
    internal convenience init(
        _ code: String,
        ipa: String?,
        replyGate: AsyncStream<Void>?,
        availabilityGate: AsyncStream<Void>?
    ) {
        self.init(
            code,
            ipa: ipa,
            kind: .word,
            context: "",
            replyGate: replyGate,
            availabilityGate: availabilityGate
        )
    }

    /// Makes an engine that answers with a word, whose reply can wait for the test.
    ///
    /// - Parameters:
    ///   - code: Its source code.
    ///   - ipa: The pronunciation it gives, in stored form; nil when it gives nothing.
    ///   - replyGate: A signal each reply waits for, if any.
    internal convenience init(_ code: String, ipa: String?, replyGate: AsyncStream<Void>?) {
        self.init(code, ipa: ipa, replyGate: replyGate, availabilityGate: nil)
    }

    /// Makes an engine that answers with a word at once.
    ///
    /// - Parameters:
    ///   - code: Its source code.
    ///   - ipa: The pronunciation it gives, in stored form; nil when it gives nothing.
    internal convenience init(_ code: String, ipa: String?) {
        self.init(code, ipa: ipa, replyGate: nil, availabilityGate: nil)
    }

    /// Whether the caller is on the main thread.
    ///
    /// - Returns: True on the main thread.
    private static func isOnMainThread() -> Bool {
        Thread.isMainThread
    }

    /// Makes the engine available or not.
    ///
    /// - Parameter isAvailable: Whether it can answer from now on.
    internal func setAvailable(_ isAvailable: Bool) {
        state.withLock { $0.isAvailable = isAvailable }
    }

    /// Counts the warm-up, and where it ran.
    internal func prewarm() {
        let onMain = Self.isOnMainThread()
        state.withLock { state in
            state.prewarms += 1
            state.mainThreadCalls += onMain ? 1 : 0
        }
    }

    /// Whether the engine can answer now, once the test lets the check go on.
    ///
    /// - Returns: What the test set; true at first.
    internal func isAvailable() async -> Bool {
        let onMain = Self.isOnMainThread()
        state.withLock { state in
            state.checks += 1
            state.mainThreadCalls += onMain ? 1 : 0
        }
        if let availabilityGate {
            for await _ in availabilityGate {
                break
            }
        }
        return state.withLock { $0.isAvailable }
    }

    /// The fixed pronunciation, spelled as the query, once the test lets the reply go on.
    ///
    /// - Parameters:
    ///   - query: The query.
    ///   - attempt: The attempt; a retry gives nothing, as the answer would not change.
    /// - Returns: One record, or nothing.
    internal func reply(to query: String, attempt: Int) async -> EngineReply {
        guard attempt == 0 else {
            return .nothing
        }
        state.withLock { $0.asks += 1 }
        if let replyGate {
            for await _ in replyGate {
                break
            }
        }
        guard let ipa,
            let record = try? Record(
                spelling: query,
                kind: kind,
                pronunciations: [RecordPronunciation(ipa: ipa)],
                context: context
            )
        else {
            return .nothing
        }
        return .records([record])
    }

    /// Lets the stand-in go when the test does.
    deinit {
        // Nothing to release.
    }
}
