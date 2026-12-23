import Foundation

/// A review chunk waiting for its answers in `data/work/review/` (REQ-REV-2).
internal struct ReviewChunk<Line: ReviewLine> {
    /// The chunk's name.
    internal let name: ReviewChunkName

    /// The repository's folder.
    internal let root: URL

    /// Its files.
    internal var files: ChunkFiles {
        ChunkFiles(folder: ReviewChunkName.waitingFolder(root: root), name: name.description)
    }

    /// Writes a new chunk.
    ///
    /// - Parameter lines: Its lines, the hidden ones among them.
    /// - Throws: `PipelineError.writeFailed`.
    internal func write(_ lines: [Line]) throws(PipelineError) {
        try files.write(
            lines: lines.enumerated().map { $1.line(number: $0 + 1) }, questions: lines)
    }

    /// The chunk's lines, the hidden ones among them.
    ///
    /// - Returns: The lines, in order.
    /// - Throws: `PipelineError.missingInput` when the chunk is not waiting.
    internal func lines() throws(PipelineError) -> [Line] {
        try CategoryLines.read(
            files.questionsFile, path: "\(PipelineConstants.reviewWorkFolder)/\(name)")
    }

    /// The answers of every part, joined in order; a line that is no answer is nil.
    ///
    /// - Returns: The answers.
    /// - Throws: `PipelineError.missingInput` when a part cannot be read.
    internal func answers() throws(PipelineError) -> [Line.Answer?] {
        try files.answerLines().map(Line.Answer.read)
    }

    /// The lines no part answers yet, as the next subagent is given them after a cut-off.
    ///
    /// - Returns: The lines.
    /// - Throws: `PipelineError` when a file cannot be read.
    internal func unanswered() throws(PipelineError) -> [String] {
        let answered = Set(try answers().compactMap { $0?.number })
        return try lines().enumerated()
            .filter { !answered.contains($0.offset + 1) }
            .map { $0.element.line(number: $0.offset + 1) }
    }
}
