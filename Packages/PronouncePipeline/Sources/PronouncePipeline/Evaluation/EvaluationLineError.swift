/// Why a line of the evaluation set cannot be read.
internal struct EvaluationLineError: Error {
    /// The reason, in words.
    internal let reason: String
}
