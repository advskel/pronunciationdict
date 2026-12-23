/// A subagent's answer to one line of a review chunk (REQ-REV-2).
internal protocol ReviewAnswerLine: Decodable, Sendable {
    /// The line's number, from 1.
    var number: Int { get }
}
