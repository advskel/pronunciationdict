import PronounceKit

/// A line of the review's list `order`, asked or hidden (REQ-REV-5, REQ-REV-6, REQ-REV-11).
internal struct OrderLine: ReviewLine {
    /// What it asks, which says nothing of the answer.
    internal let question: OrderQuestion

    /// What a right answer says, for a hidden line.
    internal var expected: HiddenAnswer?

    /// The spelling.
    internal var subject: String { question.spelling }

    /// Whether it is hidden.
    internal var isHidden: Bool { expected != nil }

    /// The sort of a hidden line.
    internal var hiddenGroup: String { expected?.sort.rawValue ?? "" }

    /// The fingerprint of the spelling's entries.
    internal var fingerprint: String { question.fingerprint }

    /// The line as a subagent is given it.
    ///
    /// - Parameter number: Its number in the chunk, from 1.
    /// - Returns: The line.
    internal func line(number: Int) -> String {
        let separator = PipelineConstants.lineSeparator
        return [String(number), question.spelling, question.text(separator: separator)]
            .joined(separator: separator)
    }

    /// Judges an answer.
    ///
    /// - Parameter answer: The answer.
    /// - Returns: The verdict.
    internal func verdict(on answer: SpellingAnswerLine) -> ReviewVerdict<SpellingAnswer> {
        guard let kept = try? SpellingRules(question: question).kept(answer) else {
            return .failed
        }
        guard let expected else {
            return .kept(kept)
        }
        return expected.isMet(by: kept) ? .right : .wrong
    }
}
