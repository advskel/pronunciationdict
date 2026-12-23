import PronounceKit

/// A line of the review's list `looks`, asked or hidden (REQ-REV-10, REQ-REV-11): a change that one
/// reviewer proposed, as two versions of which the line does not say which is today's.
internal struct LookLine: ReviewLine {
    /// The change.
    ///
    /// A hidden line's proposed version is the true one.
    internal let proposal: ReviewProposal

    /// The sort of a hidden line; nil for one that is asked.
    internal var sort: HiddenSort?

    /// What it is about.
    internal var subject: String { proposal.subject }

    /// Whether it is hidden.
    internal var isHidden: Bool { sort != nil }

    /// The sort of a hidden line.
    internal var hiddenGroup: String { sort?.rawValue ?? "" }

    /// What names the change.
    internal var fingerprint: String { proposal.identity }

    /// The number of the proposed version, 1 or 2, by a seed from the change.
    private var proposedNumber: Int {
        var seed = ChunkSeed(text: proposal.identity)
        return Bool.random(using: &seed) ? 1 : 1 + 1
    }

    /// The line as a subagent is given it.
    ///
    /// - Parameter number: Its number in the chunk, from 1.
    /// - Returns: The line.
    internal func line(number: Int) -> String {
        let versions =
            proposedNumber == 1
            ? [proposal.proposed, proposal.today] : [proposal.today, proposal.proposed]
        let told = versions.enumerated().map { "\($0 + 1) \($1.replacing("|", with: "/"))" }
        return ([String(number), proposal.subject, proposal.about] + told)
            .joined(separator: PipelineConstants.lineSeparator)
    }

    /// Judges an answer.
    ///
    /// - Parameter answer: The answer.
    /// - Returns: The verdict.
    internal func verdict(on answer: LookAnswerLine) -> ReviewVerdict<LookAnswer> {
        guard (0...1 + 1).contains(answer.pick) else {
            return .failed
        }
        let isAgreed = answer.pick == proposedNumber
        guard isHidden else {
            return .kept(
                LookAnswer(
                    identity: proposal.identity,
                    list: proposal.list,
                    spelling: proposal.subject,
                    isAgreed: isAgreed
                ))
        }
        return isAgreed ? .right : .wrong
    }
}
