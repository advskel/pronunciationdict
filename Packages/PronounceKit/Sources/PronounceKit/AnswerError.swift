/// Why a model's answer is invalid (`08` §1), so that the engine is asked once more (REQ-FB-9).
public enum AnswerError: Error, Sendable, Hashable {
    /// No record is left once those that break REQ-ANS-2 or the record format are discarded.
    case noValidRecord

    /// The answer has fewer or more records than REQ-ANS-1 allows: the number it has.
    case recordCount(Int)
}
