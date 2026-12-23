import PronounceKit

/// Applies the accepted answers about the descriptions the AI wrote (REQ-REV-12, D-444).
///
/// A confirmed description, word for word the same, loses its mark; a wrong one is replaced by the
/// source's, without a mark, once a second reviewer agrees (REQ-REV-10); any other keeps its mark.
internal struct DescriptionStep {
    /// The accepted answers.
    internal let answers: DescriptionAnswers

    /// What the second reviewers said.
    internal let looks: LookAnswers

    /// The popularity of each search key.
    internal let popularity: [String: Int]

    /// An entry with a description that is no longer the AI's.
    ///
    /// - Parameters:
    ///   - entry: The entry.
    ///   - detail: The description.
    /// - Returns: The entry.
    /// - Throws: `PipelineError.mergeFailed` for a description that breaks a text rule.
    private static func settled(_ entry: Entry, detail: String) throws(PipelineError) -> Entry {
        do {
            return try Entry(
                spelling: entry.spelling,
                kind: entry.kind,
                pronunciations: entry.pronunciations,
                context: entry.context,
                detail: detail,
                sense: entry.sense
            )
        } catch {
            throw .mergeFailed(spelling: entry.spelling, reason: "\(error)")
        }
    }

    /// Applies the answers, changing no entry's place.
    ///
    /// - Parameter entries: The entries, which it changes.
    /// - Returns: What it did, and what is to be asked of a second reviewer.
    /// - Throws: `PipelineError.mergeFailed` for a correction that breaks a text rule.
    internal func apply(to entries: inout [Entry]) throws(PipelineError) -> DescriptionOutcome {
        var outcome = DescriptionOutcome()
        var left = answers.keys
        // D-406: the AI describes no person, so nothing about one is confirmed or corrected.
        for index in entries.indices
        where entries[index].isDetailFromAI && entries[index].kind != .person {
            let entry = entries[index]
            let detail = entry.detail ?? ""
            let key = DescriptionKey(
                spelling: entry.spelling,
                kind: entry.kind.code,
                context: entry.context,
                description: detail
            )
            left.remove(key)
            guard let (list, answer) = answers.answer(for: key) else {
                outcome.unasked += 1
                continue
            }
            switch answer.judgment {
            case .confirmed:
                entries[index] = try Self.settled(entry, detail: detail)
                outcome.confirmed += 1

            case .open:
                outcome.open += 1

            case .corrected:
                let proposal = proposal(answer, of: list)
                switch looks.verdict(on: proposal) {
                case .agreed:
                    entries[index] = try Self.settled(entry, detail: proposal.proposed)
                    outcome.corrected += 1

                case .notAsked:
                    outcome.proposals.append(proposal)

                case .refused:
                    outcome.refused += 1
                }
            }
        }
        outcome.stale = left.count
        outcome.proposals.sort { first, second in
            first.popularity == second.popularity
                ? first.identity.precedesInCodePoints(second.identity)
                : first.popularity > second.popularity
        }
        return outcome
    }

    /// A correction as a second reviewer is asked about it (REQ-REV-10).
    ///
    /// - Parameters:
    ///   - answer: The answer that gives it.
    ///   - list: The list the answer is of.
    /// - Returns: The proposal.
    private func proposal(_ answer: DescriptionAnswer, of list: ReviewList) -> ReviewProposal {
        let named = answer.context.isEmpty ? answer.kind : "\(answer.kind), \(answer.context)"
        let evidence = [answer.said, answer.link].compactMap(\.self).joined(separator: ", ")
        return ReviewProposal(
            list: list.rawValue,
            subject: answer.spelling,
            about: EvidencePiece.cut(
                "Which description of it (\(named)) is right? A source: \(evidence)",
                to: PipelineConstants.evidenceLineLength),
            today: answer.description,
            proposed: answer.correction ?? answer.description,
            popularity: popularity[SpellingKeys.searchKey(answer.spelling)] ?? 1
        )
    }
}
