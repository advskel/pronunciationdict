import PronounceKit

/// How a word of the list `senses` is asked and its answer judged (REQ-REV-2, REQ-REV-3).
extension SenseControl: ReviewLine {
    /// The hidden lines of a word that is split.
    private static let split = "split"

    /// The hidden lines of a word whose sounds are only variants.
    private static let whole = "whole"

    /// The word.
    internal var subject: String { question.spelling }

    /// Whether a hidden line's word is split or whole (P-REV-3).
    internal var hiddenGroup: String { expected.isEmpty ? Self.whole : Self.split }

    /// None: an answer names its sounds by their IPA, so it holds wherever they are.
    internal var fingerprint: String { "" }

    /// An asked line, whose answer is not known.
    ///
    /// - Parameter question: What it asks.
    internal init(asking question: SenseQuestion) {
        self.init(question: question, isHidden: false, expected: [])
    }

    /// Whether an answer keeps the rules of REQ-REV-3.
    ///
    /// - Parameters:
    ///   - groups: Its groups.
    ///   - question: What it answers.
    /// - Returns: True when it does.
    private static func isValid(_ groups: [SenseGroupLine], for question: SenseQuestion)
        -> Bool
    {
        guard !groups.isEmpty else {
            return true
        }
        let numbers = Set(1...max(question.sounds.count, 1))
        return groups.count > 1 && Set(groups.flatMap(\.sounds)) == numbers
            && Set(groups.map { Set($0.sounds) }).count == groups.count
            && groups.allSatisfy { group in
                let tags = group.parts.compactMap(PronunciationTag.init(code:))
                let usages = group.sounds.flatMap { question.sounds[$0 - 1].usages }
                return Set(group.sounds).count == group.sounds.count
                    && group.sounds.contains { question.sounds[$0 - 1].lang == nil }
                    && !tags.isEmpty && tags.count == group.parts.count && Entry.isSense(tags)
                    && group.hint.map(usages.contains) != false
            }
    }

    /// An answer as it is saved: its sounds by their IPA, not their numbers.
    ///
    /// - Parameters:
    ///   - groups: Its groups, already valid.
    ///   - question: What it answers.
    /// - Returns: The answer to keep.
    private static func kept(_ groups: [SenseGroupLine], for question: SenseQuestion)
        -> SenseAnswer
    {
        SenseAnswer(
            spelling: question.spelling,
            groups: groups.map { group in
                SenseGroup(
                    sounds: group.sounds.map { question.sounds[$0 - 1].asKept },
                    parts: group.parts,
                    hint: group.hint
                )
            }
        )
    }

    /// The line as a subagent is given it.
    ///
    /// - Parameter number: Its number in the chunk, from 1.
    /// - Returns: The line.
    internal func line(number: Int) -> String {
        question.line(number: number)
    }

    /// Judges an answer (REQ-REV-3).
    ///
    /// - Parameter answer: The answer.
    /// - Returns: The verdict.
    internal func verdict(on answer: SenseAnswerLine) -> ReviewVerdict<SenseAnswer> {
        guard Self.isValid(answer.groups, for: question) else {
            return .failed
        }
        guard isHidden else {
            return .kept(Self.kept(answer.groups, for: question))
        }
        return isRight(answer.groups) ? .right : .wrong
    }
}
