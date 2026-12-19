import PronounceFallback
import Synchronization

/// A stand-in for Apple's on-phone model, whose answers a test sets, recording each ask.
internal final class StubAppleModel: AppleModelAsking {
    /// One ask: its prompt, instructions, and whether it was sampled.
    internal struct Ask: Sendable, Hashable {
        /// The prompt.
        internal let prompt: String

        /// The instructions.
        internal let instructions: String

        /// Whether it was sampled.
        internal let sampled: Bool
    }

    /// The model's availability.
    private let available: AppleModelAvailability

    /// The answers still to give, in order; nil throws as the model would on a refusal.
    private let answers: Mutex<[AppleModelAnswer?]>

    /// The asks, in order.
    private let log = Mutex<[Ask]>([])

    /// The asks, in order.
    internal var asks: [Ask] { log.withLock { $0 } }

    /// The warm-ups, in order: each one's instructions and opening.
    private let warmUpLog = Mutex<[[String]]>([])

    /// The warm-ups, in order: each one's instructions and opening.
    internal var prewarms: [[String]] { warmUpLog.withLock { $0 } }

    /// Makes a stand-in.
    ///
    /// - Parameters:
    ///   - available: Its availability.
    ///   - answers: Its answers, in order; nil for an error.
    internal init(_ available: AppleModelAvailability, answers: [AppleModelAnswer?]) {
        self.available = available
        self.answers = Mutex(answers)
    }

    /// Makes an available stand-in.
    ///
    /// - Parameter answers: Its answers, in order; nil for an error.
    internal convenience init(answers: [AppleModelAnswer?]) {
        self.init(.available, answers: answers)
    }

    /// The availability the test set.
    ///
    /// - Returns: The availability.
    internal func availability() -> AppleModelAvailability {
        available
    }

    /// The next answer.
    ///
    /// - Parameters:
    ///   - prompt: The prompt.
    ///   - instructions: The instructions.
    ///   - sampled: Whether to sample.
    /// - Returns: The answer.
    /// - Throws: `CancellationError` for a nil answer.
    internal func answer(to prompt: String, instructions: String, sampled: Bool) throws
        -> AppleModelAnswer
    {
        log.withLock { asks in
            asks.append(Ask(prompt: prompt, instructions: instructions, sampled: sampled))
        }
        let next = answers.withLock { $0.isEmpty ? nil : $0.removeFirst() }
        guard let next else {
            throw CancellationError()
        }
        return next
    }

    /// Records a warm-up.
    ///
    /// - Parameters:
    ///   - instructions: The instructions.
    ///   - opening: The prompt's opening.
    internal func prewarm(instructions: String, opening: String) {
        warmUpLog.withLock { $0.append([instructions, opening]) }
    }

    /// Lets the stand-in go when the test does.
    deinit {
        // Nothing to release.
    }
}
