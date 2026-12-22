import Foundation

/// A category chunk waiting for its answers in `data/work/categories/`: its lines as the
/// subagent is given them, its questions beside them, and the answer parts written so far
/// (REQ-CAT-6).
internal struct CategoryChunk {
    /// The chunk's name.
    internal let name: CategoryChunkName

    /// The repository's folder.
    internal let root: URL

    /// Its files.
    private var files: ChunkFiles {
        ChunkFiles(folder: Self.folder(root: root), name: name.description)
    }

    /// The answer parts written so far, in order of their numbers.
    internal var parts: [URL] { files.parts }

    /// The number the next answer part takes.
    internal var nextPartNumber: Int { files.nextPartNumber }

    /// The folder of waiting chunks.
    ///
    /// - Parameter root: The repository's folder.
    /// - Returns: The folder.
    private static func folder(root: URL) -> URL {
        root.appendingPathComponent(PipelineConstants.categoryWorkFolder)
    }

    /// The names of every chunk waiting, in order.
    ///
    /// - Parameter root: The repository's folder.
    /// - Returns: The names.
    internal static func names(root: URL) -> [CategoryChunkName] {
        ChunkFiles.names(in: folder(root: root)).compactMap(CategoryChunkName.init).sorted()
    }

    /// One line as the subagent is given it: its number, the spelling, its context when it is a
    /// topic, its numbered sounds, and what is known already.
    ///
    /// - Parameters:
    ///   - question: The question.
    ///   - number: The line's number, from 1.
    /// - Returns: The line.
    internal static func line(of question: CategoryQuestion, number: Int) -> String {
        let sounds = question.sounds.enumerated()
            .map { "\($0 + 1) \($1)" }
            .joined(separator: ", ")
        let cells =
            question.list == .topicEntries
            ? [question.spelling, question.context, question.known.first ?? ""]
            : [question.spelling, sounds, question.known.joined(separator: "; ")]
        return ([String(number)] + cells).joined(separator: PipelineConstants.lineSeparator)
    }

    /// Writes a new chunk.
    ///
    /// - Parameter lines: Its lines, the hidden ones among them.
    /// - Throws: `PipelineError.writeFailed`.
    internal func write(_ lines: [CategoryControl]) throws(PipelineError) {
        try files.write(
            lines: lines.enumerated().map { index, line in
                Self.line(of: line.question, number: index + 1)
            },
            questions: lines
        )
    }

    /// The chunk's lines, the hidden ones among them.
    ///
    /// - Returns: The lines, in order.
    /// - Throws: `PipelineError.missingInput` when the chunk is not waiting.
    internal func lines() throws(PipelineError) -> [CategoryControl] {
        try CategoryLines.read(
            files.questionsFile, path: "\(PipelineConstants.categoryWorkFolder)/\(name)")
    }

    /// The answers of every part, joined in order; a line that is no answer is nil.
    ///
    /// - Returns: The answers.
    /// - Throws: `PipelineError.missingInput` when a part cannot be read.
    internal func answers() throws(PipelineError) -> [CategoryAnswerLine?] {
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
            .map { Self.line(of: $0.element.question, number: $0.offset + 1) }
    }

    /// Deletes the answer parts, after a rejection.
    ///
    /// - Throws: `PipelineError.writeFailed`.
    internal func removeParts() throws(PipelineError) {
        try files.removeParts()
    }

    /// Deletes every file of the chunk, once it is accepted.
    ///
    /// - Throws: `PipelineError.writeFailed`.
    internal func removeAll() throws(PipelineError) {
        try files.removeAll()
    }
}
