import PronounceKit

/// A line of the review's list `say`, asked or hidden (REQ-REV-7, REQ-REV-11): a spelling with one
/// meaning and one sound, or the first meaning of one with more.
internal struct SayLine: ReviewLine {
    /// What it asks: one meaning, and our sounds, which the line does not show.
    internal var question: OrderQuestion

    /// What a right answer says, for a hidden line.
    internal var expected: HiddenAnswer?

    /// Whether the line ends with our pronunciation, so that an answer without one says that ours
    /// is right (M31's pilot).
    internal var isShown = false

    /// The spelling.
    internal var subject: String { question.spelling }

    /// Whether it is hidden.
    internal var isHidden: Bool { expected != nil }

    /// The sort of a hidden line.
    internal var hiddenGroup: String { expected?.sort.rawValue ?? "" }

    /// The fingerprint of the spelling's entries.
    internal var fingerprint: String { question.fingerprint }

    /// Whether it belongs to stage B, which is asked before stage C (REQ-REV-7): its spelling is
    /// popular, or the AI wrote its description.
    internal var isAskedFirst: Bool {
        question.popularity >= PipelineConstants.reviewPopularFrom
            || question.meanings.contains(where: \.isDetailFromAI)
    }

    /// Our pronunciation.
    private var ours: String { question.sounds.first ?? "" }

    /// The line as a subagent is given it.
    ///
    /// - Parameter number: Its number in the chunk, from 1.
    /// - Returns: The line.
    internal func line(number: Int) -> String {
        let told = question.meanings.map { $0.text(isMarked: true) }
        let said = isShown ? ["/\(ours)/"] : []
        return ([String(number), question.spelling] + told + said)
            .joined(separator: PipelineConstants.lineSeparator)
    }

    /// The line with or without our pronunciation.
    ///
    /// - Parameter ours: Whether it shows it.
    /// - Returns: The line.
    internal func showing(_ ours: Bool) -> Self {
        var line = self
        line.isShown = ours
        return line
    }

    /// Judges an answer (REQ-REV-7): kept only where it differs from what we have.
    ///
    /// - Parameter answer: The answer.
    /// - Returns: The verdict.
    internal func verdict(on answer: SpellingAnswerLine) -> ReviewVerdict<SpellingAnswer> {
        guard let kept = try? kept(answer) else {
            return .failed
        }
        guard let expected else {
            return .kept(kept.isEmpty ? nil : kept)
        }
        return expected.isMet(by: kept) ? .right : .wrong
    }

    /// The answer as it is saved: its pronunciation only where ours is not the same (REQ-MRG-2).
    ///
    /// - Parameter answer: The answer.
    /// - Returns: What it says that differs from what we have.
    /// - Throws: `ReviewAnswerError` for one that breaks a rule.
    private func kept(_ answer: SpellingAnswerLine) throws(ReviewAnswerError) -> SpellingAnswer {
        var kept = try SpellingRules(question: question).kept(answer)
        guard let given = answer.ipa else {
            guard isShown else {
                throw ReviewAnswerError(reason: "no pronunciation")
            }
            return kept
        }
        // REQ-REV-14: compared in General American form.
        let own = question.sounds.compactMap { try? AmericanIPA($0) }
        let theirs = try SpellingRules.american(given, near: own)
        let isSame = PronunciationScore(answer: theirs, accepted: own).isExact
        kept.ipa = isSame ? nil : theirs.text
        return kept
    }
}
