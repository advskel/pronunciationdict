import Foundation

/// The accepted answers of the review's list `senses`, from `data/review/` (REQ-REV-3).
internal struct SenseAnswers: Sendable {
    /// No answers.
    internal static let empty = Self([])

    /// The answers, by the word's exact spelling.
    private let bySpelling: [ExactText: SenseAnswer]

    /// Indexes answers.
    ///
    /// - Parameter answers: The answers; of two for one word, the later counts.
    internal init(_ answers: [SenseAnswer]) {
        bySpelling = Dictionary(answers.map { (ExactText($0.spelling), $0) }) { _, later in later }
    }

    /// Reads the files `senses-<n>.jsonl` of a folder.
    ///
    /// - Parameters:
    ///   - folder: The folder, `data/review/` or the fixture's.
    ///   - path: Its path from the repository's folder, for errors.
    /// - Returns: The answers; none when the folder has none.
    /// - Throws: `PipelineError` for a file that cannot be read or a line that is no answer.
    internal static func read(folder: URL, path: String) throws(PipelineError) -> Self {
        let files = (try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []
        let suffix = "." + PipelineConstants.recordsExtension
        let names = files.filter { $0.hasSuffix(suffix) }
            .compactMap { ReviewChunkName(String($0.dropLast(suffix.count))) }
        var answers: [SenseAnswer] = []
        for name in names.sorted() {
            answers += try CategoryLines.read(
                folder.appendingPathComponent("\(name)\(suffix)"), path: "\(path)/\(name)\(suffix)")
        }
        return Self(answers)
    }

    /// The answer for a word.
    ///
    /// - Parameter spelling: Its spelling.
    /// - Returns: The answer, or nil.
    internal func answer(for spelling: String) -> SenseAnswer? {
        bySpelling[ExactText(spelling)]
    }
}
