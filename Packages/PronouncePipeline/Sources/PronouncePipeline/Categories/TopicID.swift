/// What names one `topic` entry: its spelling and its context, as exact text (REQ-CAT-2).
internal struct TopicID: Hashable, Sendable {
    /// The spelling.
    private let spelling: ExactText

    /// The context.
    private let context: ExactText

    /// Makes an identity.
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - context: The context.
    internal init(spelling: String, context: String) {
        self.spelling = ExactText(spelling)
        self.context = ExactText(context)
    }
}
