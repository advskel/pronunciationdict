import FoundationModels

/// Apple's on-phone model as the system gives it (REQ-FB-3), with nothing sent off the phone
/// (D-49).
///
/// Each ask has a session of its own, since a session takes one request at a time. The first
/// ask is greedy and the retry samples with a fixed seed (P-FB-6, D-265). A warm-up prepares the
/// next greedy ask's session, which that ask then takes (REQ-FB-11, D-273).
public struct SystemAppleModel: AppleModelAsking {
    /// The session a warm-up prepared, with its instructions, until an ask takes it; an
    /// `AnyObject` since the session's type needs P-VER-3.
    private let prepared = PreparedSession()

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

    /// Makes a session, loads the model, and has it read the instructions and the prompt's
    /// opening, keeping the session for the next greedy ask (REQ-FB-11, D-273).
    ///
    /// - Parameters:
    ///   - instructions: The instructions.
    ///   - opening: The prompt's opening.
    public func prewarm(instructions: String, opening: String) {
        guard #available(iOS 26, macOS 26, *) else {
            return
        }
        let session = LanguageModelSession(model: .default, instructions: instructions)
        session.prewarm(promptPrefix: Prompt(opening))
        prepared.keep(session, instructions: instructions)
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
        // D-273: a greedy ask takes the session a warm-up prepared with the same instructions; it
        // has asked nothing, so it is still a session of its own.
        let warm = sampled ? nil : prepared.take(instructions: instructions)
        let session =
            warm as? LanguageModelSession
            ?? LanguageModelSession(model: .default, instructions: instructions)
        let response = try await session.respond(
            to: prompt, generating: GuidedAnswer.self, options: Self.options(sampled: sampled))
        return response.content.answer
    }
}
