import Foundation

/// A review chunk waiting for its answers in `data/work/review/` (REQ-REV-2).
internal struct ReviewChunk {
    /// The chunk's name.
    internal let name: ReviewChunkName

    /// The repository's folder.
    internal let root: URL

    /// Its files.
    internal var files: ChunkFiles {
        ChunkFiles(folder: Self.folder(root: root), name: name.description)
    }

    /// The folder of waiting chunks.
    ///
    /// - Parameter root: The repository's folder.
    /// - Returns: The folder.
    private static func folder(root: URL) -> URL {
        root.appendingPathComponent(PipelineConstants.reviewWorkFolder)
    }

    /// The names of every chunk waiting, in order.
    ///
    /// - Parameter root: The repository's folder.
    /// - Returns: The names.
    internal static func names(root: URL) -> [ReviewChunkName] {
        ChunkFiles.names(in: folder(root: root)).compactMap(ReviewChunkName.init).sorted()
    }

    /// Writes a new chunk.
    ///
    /// - Parameter lines: Its lines, the hidden ones among them.
    /// - Throws: `PipelineError.writeFailed`.
    internal func write(_ lines: [SenseControl]) throws(PipelineError) {
        try files.write(
            lines: lines.enumerated().map { $1.question.line(number: $0 + 1) }, questions: lines)
    }

    /// The chunk's lines, the hidden ones among them.
    ///
    /// - Returns: The lines, in order.
    /// - Throws: `PipelineError.missingInput` when the chunk is not waiting.
    internal func lines() throws(PipelineError) -> [SenseControl] {
        try CategoryLines.read(
            files.questionsFile, path: "\(PipelineConstants.reviewWorkFolder)/\(name)")
    }

    /// The answers of every part, joined in order; a line that is no answer is nil.
    ///
    /// - Returns: The answers.
    /// - Throws: `PipelineError.missingInput` when a part cannot be read.
    internal func answers() throws(PipelineError) -> [SenseAnswerLine?] {
        try files.answers()
    }

    /// The lines no part answers yet, as the next subagent is given them after a cut-off.
    ///
    /// - Returns: The lines.
    /// - Throws: `PipelineError` when a file cannot be read.
    internal func unanswered() throws(PipelineError) -> [String] {
        let answered = Set(try answers().compactMap { $0?.number })
        return try lines().enumerated()
            .filter { !answered.contains($0.offset + 1) }
            .map { $0.element.question.line(number: $0.offset + 1) }
    }
}
