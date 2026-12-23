import PronounceKit

/// A line of the review's list `search`: a description no evidence settled, to be looked up on the
/// web (REQ-REV-9).
///
/// The list has no hidden lines.
internal struct SearchLine: ReviewLine {
    /// The question.
    internal let question: DescriptionQuestion

    /// What the line is about.
    internal var subject: String { question.spelling }

    /// Never: the list hides none (P-REV-10).
    internal var isHidden: Bool { false }

    /// None.
    internal var hiddenGroup: String { "" }

    /// None: an answer holds for its exact description.
    internal var fingerprint: String { "" }

    /// The line as a subagent is given it.
    ///
    /// - Parameter number: Its number in the chunk, from 1.
    /// - Returns: The line.
    internal func line(number: Int) -> String {
        ([String(number)] + question.cells).joined(separator: PipelineConstants.lineSeparator)
    }

    /// Judges an answer (REQ-REV-9).
    ///
    /// - Parameter answer: The answer.
    /// - Returns: The verdict.
    internal func verdict(on answer: SearchAnswerLine) -> ReviewVerdict<DescriptionAnswer> {
        let kept = DescriptionAnswer.checked(
            question,
            judgment: answer.judgment,
            correction: answer.correction,
            link: answer.page,
            said: nil
        )
        return kept.map { .kept($0) } ?? .failed
    }
}
