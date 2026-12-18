/// The way Apple's on-phone model is asked: the system's model in the app, a stand-in in tests,
/// which never run the real model (REQ-DEV-5).
public protocol AppleModelAsking: Sendable {
    /// Whether the model can answer now (REQ-FB-5).
    ///
    /// - Returns: The model's availability.
    func availability() -> AppleModelAvailability

    /// Asks the model once, in a session of its own, through guided generation (REQ-FB-3).
    ///
    /// - Parameters:
    ///   - prompt: The prompt.
    ///   - instructions: The instructions.
    ///   - sampled: False for the greedy first ask; true for REQ-FB-9's retry, which samples
    ///     with a fixed seed (P-FB-6, D-265).
    /// - Returns: The model's answer.
    /// - Throws: Any error of the model, such as a refusal or an unsupported language.
    func answer(to prompt: String, instructions: String, sampled: Bool) async throws
        -> AppleModelAnswer
}
