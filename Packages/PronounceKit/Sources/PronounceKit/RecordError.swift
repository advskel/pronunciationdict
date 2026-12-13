/// Why a record was rejected: the field and what is wrong with it (REQ-REC-1, REQ-REC-3).
///
/// A rejected record is never repaired.
public struct RecordError: Error, Sendable, Hashable, CustomStringConvertible {
    /// The field, such as `prons[1].lang`; empty when the whole line is at fault.
    public let field: String

    /// What is wrong.
    public let problem: RecordProblem

    /// The field and the problem, for a log of rejected rows (REQ-IMP-2).
    public var description: String { field.isEmpty ? "\(problem)" : "\(field): \(problem)" }

    /// Makes an error.
    ///
    /// - Parameters:
    ///   - field: The field, or empty for the whole line.
    ///   - problem: What is wrong.
    public init(field: String, problem: RecordProblem) {
        self.field = field
        self.problem = problem
    }
}
