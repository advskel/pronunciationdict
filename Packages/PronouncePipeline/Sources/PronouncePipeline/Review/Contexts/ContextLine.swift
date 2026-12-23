/// A line of the review's list `contexts`: a description the AI wrote, with the numbered evidence,
/// or a hidden line whose answer is certain (REQ-REV-9, REQ-REV-11).
internal struct ContextLine: ReviewLine {
    /// The sort of a hidden line.
    internal enum Control: String, Codable, Sendable {
        /// The description of another entry of the same kind, which must not be confirmed.
        case planted = "planted"

        /// The description Wikipedia itself gives, which must be confirmed.
        case sourced = "given"
    }

    /// The question.
    internal let question: DescriptionQuestion

    /// The evidence, numbered from 1 in the line.
    internal let evidence: [EvidencePiece]

    /// The sort of a hidden line; nil for one really asked.
    internal let control: Control?

    /// The round the evidence is of, when not the first (REQ-REV-8, D-449).
    internal var round: EvidenceRound?

    /// What the line is about.
    internal var subject: String { question.spelling }

    /// Whether the line is hidden among those asked.
    internal var isHidden: Bool { control != nil }

    /// The sort of a hidden line.
    internal var hiddenGroup: String { control?.rawValue ?? "" }

    /// None: an answer holds for its exact description.
    internal var fingerprint: String { "" }

    /// The line as a subagent is given it.
    ///
    /// - Parameter number: Its number in the chunk, from 1.
    /// - Returns: The line.
    internal func line(number: Int) -> String {
        let pieces = evidence.enumerated().map { "\($0 + 1) \($1.text)" }
        return ([String(number)] + question.cells + pieces)
            .joined(separator: PipelineConstants.lineSeparator)
    }

    /// Judges an answer (REQ-REV-9, REQ-REV-11).
    ///
    /// - Parameter answer: The answer.
    /// - Returns: The verdict.
    internal func verdict(on answer: ContextAnswerLine) -> ReviewVerdict<DescriptionAnswer> {
        let piece = answer.piece.flatMap { number in
            evidence.indices.contains(number - 1) ? evidence[number - 1] : nil
        }
        guard
            var kept = DescriptionAnswer.checked(
                question,
                judgment: answer.judgment,
                correction: answer.correction,
                link: piece?.link,
                said: piece?.text
            )
        else {
            return .failed
        }
        kept.round = kept.judgment == .open ? round : nil
        switch control {
        case nil:
            return .kept(kept)

        case .planted:
            return kept.judgment == .confirmed ? .wrong : .right

        case .sourced:
            return kept.judgment == .confirmed ? .right : .wrong
        }
    }
}
