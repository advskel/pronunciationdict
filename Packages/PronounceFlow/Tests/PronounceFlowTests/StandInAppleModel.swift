import PronounceFallback

/// A stand-in for Apple's on-phone model that always gives one answer, so the real engine's
/// code runs without the model (REQ-DEV-5).
internal struct StandInAppleModel: AppleModelAsking {
    /// The answer.
    private let answer: AppleModelAnswer

    /// Makes a stand-in.
    ///
    /// - Parameter answer: The answer it gives.
    internal init(_ answer: AppleModelAnswer) {
        self.answer = answer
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
}
