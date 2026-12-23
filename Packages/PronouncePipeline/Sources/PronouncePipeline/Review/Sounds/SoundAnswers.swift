import Foundation

/// The accepted answers of the review's list `sounds`, from `data/review/` (REQ-REV-15).
internal struct SoundAnswers: Sendable {
    /// No answers.
    internal static let empty = Self([])

    /// The answers, by their question's `identity`.
    private let byIdentity: [String: SoundAnswer]

    /// The questions answered, by their `identity`.
    internal var identities: Set<String> { Set(byIdentity.keys) }

    /// Indexes answers; of two to one question, the later counts.
    ///
    /// - Parameter answers: The answers.
    internal init(_ answers: [SoundAnswer]) {
        byIdentity = Dictionary(answers.map { ($0.identity, $0) }) { _, later in later }
    }

    /// Reads the files `sounds-<n>.jsonl` of a folder.
    ///
    /// - Parameters:
    ///   - folder: The folder, `data/review/` or the fixture's.
    ///   - path: Its path from the repository's folder, for errors.
    /// - Returns: The answers; none when the folder has none.
    /// - Throws: `PipelineError` for a file that cannot be read or a line that is no answer.
    internal static func read(folder: URL, path: String) throws(PipelineError) -> Self {
        var answers: [SoundAnswer] = []
        for name in ReviewChunkName.accepted(.sounds, in: folder) {
            let file = "\(name).\(PipelineConstants.recordsExtension)"
            answers += try CategoryLines.read(
                folder.appendingPathComponent(file), path: "\(path)/\(file)")
        }
        return Self(answers)
    }

    /// The answer to a question.
    ///
    /// - Parameter question: The question.
    /// - Returns: The answer, or nil when it was never asked, or was asked of other sounds.
    internal func answer(to question: SoundQuestion) -> SoundAnswer? {
        byIdentity[question.identity]
    }
}
