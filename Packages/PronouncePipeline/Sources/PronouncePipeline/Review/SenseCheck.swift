import PronounceKit

/// The judgment of one review chunk's answers (REQ-REV-3, P-REV-4).
internal struct SenseCheck: Sendable {
    /// The lines asked, the hidden ones included.
    internal let asked: Int

    /// How many lines failed, and one more for each answer to no line.
    internal let failures: Int

    /// The hidden lines.
    internal let hidden: Int

    /// The hidden lines answered rightly.
    internal let right: Int

    /// What was accepted, hidden lines left out.
    internal let kept: [SenseAnswer]

    /// The lines that failed, hidden ones left out, as they are printed.
    internal let failed: [String]

    /// The hidden lines answered wrongly, as they are printed.
    internal let wrong: [String]

    /// Whether the chunk is accepted (P-REV-4).
    internal var isAccepted: Bool {
        right >= PipelineConstants.reviewFewestRight
            && Double(failures) <= PipelineConstants.reviewLargestFailure * Double(asked)
    }

    /// Judges a chunk.
    ///
    /// - Parameters:
    ///   - lines: Its lines, the hidden ones among them.
    ///   - answers: The answers, nil for a line that is none.
    internal init(lines: [SenseControl], answers: [SenseAnswerLine?]) {
        let numbers = 1...max(lines.count, 1)
        let given = Dictionary(
            grouping: answers.compactMap(\.self).filter { numbers.contains($0.number) },
            by: \.number)
        var failureCount = answers.count - given.values.map(\.count).reduce(0, +)
        var rightCount = 0
        var accepted: [SenseAnswer] = []
        var failedLines: [String] = []
        var wrongLines: [String] = []
        for (index, line) in lines.enumerated() {
            let own = given[index + 1] ?? []
            let answer = own.first.flatMap { own.count == 1 ? $0 : nil }
            let isValid = answer.map { Self.isValid($0.groups, for: line.question) } == true
            let shown = line.question.line(number: index + 1)
            failureCount += isValid ? 0 : 1
            if !line.isHidden {
                if let answer, isValid {
                    accepted.append(Self.kept(answer.groups, for: line.question))
                } else {
                    failedLines.append(shown)
                }
            } else if let answer, isValid, line.isRight(answer.groups) {
                rightCount += 1
            } else {
                let said = answer?.groups.map { "\($0.sounds) \($0.parts)" } ?? ["none"]
                wrongLines.append("\(shown) => \(said.joined(separator: "; "))")
            }
        }
        asked = lines.count
        failures = failureCount
        hidden = lines.count(where: \.isHidden)
        right = rightCount
        kept = accepted
        failed = failedLines
        wrong = wrongLines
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
}
