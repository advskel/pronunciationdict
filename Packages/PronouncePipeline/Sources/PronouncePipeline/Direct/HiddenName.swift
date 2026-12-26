/// A name whose sound is known, hidden among the lines of a call to check it (REQ-GEN-12).
internal struct HiddenName: Hashable, Sendable {
    /// What parts the accepted sounds in the file.
    private static let separator = ", "

    /// How many cells a line has.
    private static let cellCount = 3

    /// The line that asks it.
    internal let question: DirectQuestion

    /// The sounds that a guide or a dictionary gives.
    internal let accepted: [String]

    /// Reads the file: a name, its countries, and its sounds a line, tab-separated.
    ///
    /// - Parameter text: The file's text.
    /// - Returns: The hidden names.
    internal static func list(_ text: String) -> [Self] {
        text.split(whereSeparator: \.isNewline).compactMap { line in
            let cells = line.split(separator: "\t", omittingEmptySubsequences: false)
                .map(String.init)
            guard cells.count == cellCount else {
                return nil
            }
            return Self(
                question: DirectQuestion(name: cells[0], hint: cells[1]),
                accepted: cells[cellCount - 1].components(separatedBy: separator))
        }
    }

    /// Whether an answer is a close match of an accepted sound (P-EVAL-3).
    ///
    /// - Parameter answer: The answer.
    /// - Returns: True when it is.
    internal func isClose(_ answer: ShortAnswer) -> Bool {
        guard case .record(let record) = answer else {
            return false
        }
        let line = GapLine(spelling: question.name)
        return ChunkCheck.isClose(record, canary: Canary(line: line, accepted: accepted))
    }
}
