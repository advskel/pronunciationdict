/// Why an answer of the review breaks a rule of its list (REQ-REV-6), so that its line fails.
internal struct ReviewAnswerError: Error, Hashable {
    /// What is wrong.
    internal let reason: String
}
