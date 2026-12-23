/// A line of the review's list `sounds`, asked or hidden (REQ-REV-11, REQ-REV-15).
internal struct SoundLine: ReviewLine {
    /// What it asks.
    internal let question: SoundQuestion

    /// The pronunciations that are right, for a hidden line; none for one that is asked.
    internal var expected: [String] = []

    /// The spelling.
    internal var subject: String { question.spelling }

    /// Whether it is hidden.
    internal var isHidden: Bool { !expected.isEmpty }

    /// Whether all pronunciations of a hidden line are right, or one is planted; nil for a line
    /// that is asked.
    internal var sort: HiddenSort? {
        guard isHidden else {
            return nil
        }
        return expected.count == question.sounds.count ? .variants : .planted
    }

    /// The sort of a hidden line.
    internal var hiddenGroup: String { sort?.rawValue ?? "" }

    /// What names the question.
    internal var fingerprint: String { question.identity }

    /// The line as a subagent is given it.
    ///
    /// - Parameter number: Its number in the chunk, from 1.
    /// - Returns: The line.
    internal func line(number: Int) -> String { question.line(number: number) }

    /// Judges an answer: a hidden line's must name the right pronunciations, all of them and no
    /// other.
    ///
    /// - Parameter answer: The answer.
    /// - Returns: The verdict.
    internal func verdict(on answer: SoundAnswerLine) -> ReviewVerdict<SoundAnswer> {
        guard let kept = try? kept(answer) else {
            return .failed
        }
        guard isHidden else {
            return .kept(kept)
        }
        return Set(kept.right) == Set(expected) ? .right : .wrong
    }

    /// An answer as it is saved.
    ///
    /// - Parameter answer: The answer.
    /// - Returns: The pronunciations it names; its own only where it names none.
    /// - Throws: `ReviewAnswerError` for one that breaks a rule.
    private func kept(_ answer: SoundAnswerLine) throws(ReviewAnswerError) -> SoundAnswer {
        let right = try question.sounds(named: answer.letters)
        var own: String?
        if right.isEmpty, let given = answer.ipa {
            own = try SpellingRules.american(given, near: nil).text
        }
        return SoundAnswer(
            identity: question.identity, spelling: question.spelling, right: right, own: own)
    }
}
