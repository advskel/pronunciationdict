/// One word the review's list `senses` asks about (REQ-REV-1), one line of
/// `data/out/senses.jsonl`.
internal struct SenseQuestion: Codable, Hashable, Sendable {
    /// The word, as the dictionary spells it.
    internal let spelling: String

    /// Its sounds, in the dictionary's order.
    internal let sounds: [SenseQuestionSound]

    /// The popularity of its search key (P-SRCH-7).
    internal let popularity: Int

    /// The line as the subagent is given it.
    ///
    /// - Parameter number: The line's number, from 1.
    /// - Returns: The line.
    internal func line(number: Int) -> String {
        let named = sounds.enumerated().map { "\($0 + 1) \($1.shown)" }.joined(separator: ", ")
        return [String(number), spelling, named].joined(separator: PipelineConstants.lineSeparator)
    }
}
