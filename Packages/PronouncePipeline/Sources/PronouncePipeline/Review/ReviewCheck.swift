/// The judgment of a review chunk's answers (REQ-REV-3, REQ-REV-11, P-REV-4, P-REV-11).
internal struct ReviewCheck<Line: ReviewLine>: Sendable {
    /// The lines of the chunk, hidden ones included.
    internal let asked: Int

    /// The lines whose answer is missing, doubled, or invalid, and the answers to no line.
    internal let failures: Int

    /// The hidden lines.
    internal let hidden: Int

    /// The hidden lines answered rightly.
    internal let right: Int

    /// The answers kept, as they are saved.
    internal let kept: [Line.Kept]

    /// The fingerprints of the asked lines with a valid answer (REQ-REV-5).
    internal let fingerprints: [String]

    /// The asked lines that failed, as the subagent was given them.
    internal let failed: [String]

    /// The hidden lines not answered rightly, as the subagent was given them.
    internal let wrong: [String]

    /// Whether the chunk is accepted (P-REV-4, P-REV-11).
    internal var isAccepted: Bool {
        Double(right) >= PipelineConstants.reviewFewestRight * Double(hidden)
            && Double(failures) <= PipelineConstants.reviewLargestFailure * Double(asked)
    }

    /// Judges a chunk.
    ///
    /// - Parameters:
    ///   - lines: The chunk's lines, in order.
    ///   - answers: The answers of every part; nil for a line that is no answer.
    internal init(lines: [Line], answers: [Line.Answer?]) {
        let numbers = 1...max(lines.count, 1)
        let given = Dictionary(
            grouping: answers.compactMap(\.self).filter { numbers.contains($0.number) },
            by: \.number)
        // An answer to no line, and a text that is none, is one failure each.
        var failureCount = answers.count - given.values.map(\.count).reduce(0, +)
        var rightCount = 0
        var accepted: [Line.Kept] = []
        var seen: [String] = []
        var failedLines: [String] = []
        var wrongLines: [String] = []
        for (index, line) in lines.enumerated() {
            let own = given[index + 1] ?? []
            let verdict = own.count == 1 ? line.verdict(on: own[0]) : .failed
            let shown = line.line(number: index + 1)
            switch verdict {
            case .failed:
                failureCount += 1
                if line.isHidden {
                    wrongLines.append(shown)
                } else {
                    failedLines.append(shown)
                }

            case .kept(let answer):
                accepted += answer.map { [$0] } ?? []
                seen.append(line.fingerprint)

            case .right:
                rightCount += 1

            case .wrong:
                wrongLines.append("\(shown) => \(own[0])")
            }
        }
        asked = lines.count
        failures = failureCount
        hidden = lines.count(where: \.isHidden)
        right = rightCount
        kept = accepted
        fingerprints = seen
        failed = failedLines
        wrong = wrongLines
    }
}
