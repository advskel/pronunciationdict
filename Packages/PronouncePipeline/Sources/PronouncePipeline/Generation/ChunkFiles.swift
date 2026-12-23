import Foundation

/// The files of a chunk waiting for its answers in a work folder: its lines as a subagent is given
/// them, its questions beside them, and the answer parts written so far (REQ-CAT-6, REQ-REV-2).
internal struct ChunkFiles {
    /// The folder of waiting chunks.
    internal let folder: URL

    /// The chunk's name, such as `topics-3`.
    internal let name: String

    /// The file of the lines.
    internal var linesFile: URL {
        folder.appendingPathComponent("\(name).\(PipelineConstants.chunkLinesExtension)")
    }

    /// The file of the questions.
    internal var questionsFile: URL {
        folder.appendingPathComponent("\(name)\(PipelineConstants.questionsSuffix)")
    }

    /// The answer parts written so far, in order of their numbers.
    internal var parts: [URL] {
        let prefix = "\(name)\(PipelineConstants.partInfix)"
        let suffix = "." + PipelineConstants.recordsExtension
        let files = (try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []
        let numbered = files.compactMap { file -> (Int, String)? in
            guard file.hasPrefix(prefix), file.hasSuffix(suffix),
                let number = Int(file.dropFirst(prefix.count).dropLast(suffix.count))
            else {
                return nil
            }
            return (number, file)
        }
        return numbered.sorted { $0.0 < $1.0 }.map { folder.appendingPathComponent($0.1) }
    }

    /// The number the next answer part takes.
    internal var nextPartNumber: Int {
        let numbers = parts.compactMap { url in
            let stem = url.deletingPathExtension().lastPathComponent
            return stem.components(separatedBy: PipelineConstants.partInfix).last.flatMap(Int.init)
        }
        return (numbers.max() ?? 0) + 1
    }

    /// The names of the chunks waiting in a folder: those with a file of questions.
    ///
    /// - Parameter folder: The folder.
    /// - Returns: The names, in no order.
    internal static func names(in folder: URL) -> [String] {
        let files = (try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []
        return files.filter { $0.hasSuffix(PipelineConstants.questionsSuffix) }
            .map { String($0.dropLast(PipelineConstants.questionsSuffix.count)) }
    }

    /// The answers of every part, joined in order; a line that is no answer is nil.
    ///
    /// - Returns: The answers.
    /// - Throws: `PipelineError.missingInput` when a part cannot be read.
    internal func answers<Answer: Decodable>() throws(PipelineError) -> [Answer?] {
        try answerLines().map { try? JSONDecoder().decode(Answer.self, from: Data($0.utf8)) }
    }

    /// The lines of every part, joined in order, without the blank ones.
    ///
    /// - Returns: The lines.
    /// - Throws: `PipelineError.missingInput` when a part cannot be read.
    internal func answerLines() throws(PipelineError) -> [String] {
        var lines: [String] = []
        for part in parts {
            guard let data = FileManager.default.contents(atPath: part.path),
                let text = String(data: data, encoding: .utf8)
            else {
                throw .missingInput(part.path)
            }
            lines += text.split(whereSeparator: \.isNewline)
                .filter { !$0.allSatisfy(\.isWhitespace) }
                .map(String.init)
        }
        return lines
    }

    /// Writes the chunk's lines and its questions.
    ///
    /// - Parameters:
    ///   - lines: The lines as the subagent is given them.
    ///   - questions: The questions, the hidden ones among them.
    /// - Throws: `PipelineError.writeFailed`.
    internal func write(lines: [String], questions: [some Encodable]) throws(PipelineError) {
        try SafeFile.write(Data(lines.map { $0 + "\n" }.joined().utf8), to: linesFile)
        try SafeFile.write(Data(CategoryLines.text(of: questions).utf8), to: questionsFile)
    }

    /// Deletes the answer parts, after a rejection.
    ///
    /// - Throws: `PipelineError.writeFailed`.
    internal func removeParts() throws(PipelineError) {
        try remove(parts)
    }

    /// Deletes every file of the chunk, once it is accepted.
    ///
    /// - Throws: `PipelineError.writeFailed`.
    internal func removeAll() throws(PipelineError) {
        try remove(parts + [linesFile, questionsFile])
    }

    /// Deletes files.
    ///
    /// - Parameter urls: The files.
    /// - Throws: `PipelineError.writeFailed`.
    private func remove(_ urls: [URL]) throws(PipelineError) {
        for url in urls {
            do {
                try FileManager.default.removeItem(at: url)
            } catch {
                throw .writeFailed(path: url.path, reason: error.localizedDescription)
            }
        }
    }
}
