/// One line of a review chunk, asked or hidden, of any of the review's lists (REQ-REV-2,
/// REQ-REV-5 to -11): how it reads, and how its answer is judged.
///
/// `build` and `review-evidence` write the lines to ask and the lines whose answer is certain;
/// `ReviewRunner` puts them into chunks, and `ReviewCheck` judges the answers.
internal protocol ReviewLine: Codable, Hashable, Sendable {
    /// The answer a subagent gives.
    associatedtype Answer: ReviewAnswerLine

    /// What an accepted answer leaves in `data/review/`.
    associatedtype Kept: Codable, Sendable

    /// What the line is about, such as its spelling: a chunk hides no line about what it asks.
    var subject: String { get }

    /// Whether the line is hidden among those asked, its answer certain (REQ-REV-11).
    var isHidden: Bool { get }

    /// The sort of a hidden line, such as a planted mistake: a chunk hides as many of each.
    var hiddenGroup: String { get }

    /// The fingerprint of what the line was made from, where an answer holds only for it
    /// (REQ-REV-5); empty for a list that has none.
    var fingerprint: String { get }

    /// The line as a subagent is given it.
    ///
    /// - Parameter number: Its number in the chunk, from 1.
    /// - Returns: The line.
    func line(number: Int) -> String

    /// The line with or without what we have, for a list that can ask either way (REQ-REV-7).
    ///
    /// - Parameter ours: Whether it shows what we have.
    /// - Returns: The line; itself in a list that asks in one way only.
    func showing(_ ours: Bool) -> Self

    /// Judges an answer to the line.
    ///
    /// - Parameter answer: The answer.
    /// - Returns: The verdict.
    func verdict(on answer: Answer) -> ReviewVerdict<Kept>
}

/// What most lists do.
extension ReviewLine {
    /// The line itself: most lists ask in one way only.
    ///
    /// - Returns: The line.
    internal func showing(_: Bool) -> Self { self }
}
