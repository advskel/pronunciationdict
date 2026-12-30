/// What is sent to make a batch, its fields named in the server's words but for the capitals
/// (REQ-GEN-16).
internal struct BatchBody: Encodable, Sendable {
    /// One call.
    internal struct Call: Encodable, Sendable {
        /// The call's name, by which its result is known.
        internal let customId: String

        /// What the model is asked.
        internal let params: Message
    }

    /// What the model is asked.
    internal struct Message: Encodable, Sendable {
        /// The model's ID.
        internal let model: String

        /// The most tokens it may write.
        internal let maxTokens: Int

        /// The instructions.
        internal let system: String

        /// The question.
        internal let messages: [Turn]

        /// The effort.
        internal let outputConfig: Output
    }

    /// One turn of the conversation, the only one here.
    internal struct Turn: Encodable, Sendable {
        /// Who speaks.
        internal let role: String

        /// The text.
        internal let content: String
    }

    /// How the model answers.
    internal struct Output: Encodable, Sendable {
        /// The effort.
        internal let effort: String
    }

    /// The calls.
    internal let requests: [Call]
}
