import PronounceFallback
import Synchronization

/// A stand-in for Apple's on-phone model that always gives one answer, so the real engine's
/// code runs without the model (REQ-DEV-5).
internal final class StandInAppleModel: AppleModelAsking {
    /// The answer.
    private let answer: AppleModelAnswer

    /// How many warm-ups it was asked for.
    private let warmUps = Mutex(0)

    /// How many warm-ups it was asked for.
    internal var prewarms: Int { warmUps.withLock { $0 } }

    /// Makes a stand-in.
    ///
    /// - Parameter answer: The answer it gives.
    internal init(_ answer: AppleModelAnswer) {
        self.answer = answer
    }

    /// Counts a warm-up.
    internal func prewarm(instructions _: String, opening _: String) {
        warmUps.withLock { $0 += 1 }
    }

    /// Always available.
    ///
    /// - Returns: `.available`.
    internal func availability() -> AppleModelAvailability {
        .available
    }

    /// The answer, whatever is asked.
    ///
    /// - Returns: The answer.
    internal func answer(to _: String, instructions _: String, sampled _: Bool)
        -> AppleModelAnswer
    {
        answer
    }

    /// Nothing to release.
    deinit {
        // Nothing to release.
    }
}
