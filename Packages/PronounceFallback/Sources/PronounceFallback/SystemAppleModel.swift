import FoundationModels

/// Apple's on-phone model as the system gives it (REQ-FB-3), with nothing sent off the phone
/// (D-49).
///
/// Each ask has a session of its own, since a session takes one request at a time. The first
/// ask is greedy and the retry samples with a fixed seed (P-FB-6, D-265).
public struct SystemAppleModel: AppleModelAsking {
    /// Makes the system's model.
    public init() {
        // Nothing to set: the system's model is shared.
    }

    /// The options of an ask: greedy, or sampled with a fixed seed (P-FB-6, D-265).
    ///
    /// - Parameter sampled: Whether to sample.
    /// - Returns: The options.
    @available(iOS 26, macOS 26, *)
    internal static func options(sampled: Bool) -> GenerationOptions {
        let mode: GenerationOptions.SamplingMode =
            sampled
            ? .random(
                top: FallbackConstants.appleModelRetryChoices,
                seed: FallbackConstants.appleModelRetrySeed)
            : .greedy
        return GenerationOptions(
            samplingMode: mode,
            maximumResponseTokens: FallbackConstants.appleModelResponseTokens)
    }

    /// The engine's availability for the system's (REQ-FB-5).
    ///
    /// - Parameter availability: The system's availability.
    /// - Returns: The engine's.
    @available(iOS 26, macOS 26, *)
    internal static func availability(of availability: SystemLanguageModel.Availability)
        -> AppleModelAvailability
    {
        switch availability {
        case .available:
            .available

        case .unavailable(.deviceNotEligible):
            .deviceNotEligible

        case .unavailable(.appleIntelligenceNotEnabled):
            .appleIntelligenceOff

        case .unavailable(.modelNotReady):
            .modelNotReady

        case .unavailable:
            .otherReason
        }
    }

    /// Whether the system reports the model available, on P-VER-3 (REQ-FB-3, REQ-ARCH-7).
    ///
    /// - Returns: The model's availability.
    public func availability() -> AppleModelAvailability {
        guard #available(iOS 26, macOS 26, *) else {
            return .systemTooOld
        }
        return Self.availability(of: SystemLanguageModel.default.availability)
    }

    /// Asks the model once (REQ-FB-3).
    ///
    /// - Parameters:
    ///   - prompt: The prompt.
    ///   - instructions: The instructions.
    ///   - sampled: Whether to sample, for REQ-FB-9's retry (D-265).
    /// - Returns: The model's answer.
    /// - Throws: `CancellationError` on a system older than P-VER-3, or any error of the model.
    public func answer(to prompt: String, instructions: String, sampled: Bool) async throws
        -> AppleModelAnswer
    {
        guard #available(iOS 26, macOS 26, *) else {
            throw CancellationError()
        }
        let session = LanguageModelSession(model: .default, instructions: instructions)
        let response = try await session.respond(
            to: prompt, generating: GuidedAnswer.self, options: Self.options(sampled: sampled))
        return response.content.answer
    }
}
