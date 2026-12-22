import Foundation

/// A category chunk waiting for its answers in `data/work/categories/`: its lines as the
/// subagent is given them, its questions beside them, and the answer parts written so far
/// (REQ-CAT-6).
internal struct CategoryChunk {
    /// The chunk's name.
    internal let name: CategoryChunkName

    /// The repository's folder.
    internal let root: URL

    /// The folder of waiting chunks.
    private var folder: URL { root.appendingPathComponent(PipelineConstants.categoryWorkFolder) }

    /// The file of the lines.
    internal var linesFile: URL {
        folder.appendingPathComponent("\(name).\(PipelineConstants.chunkLinesExtension)")
    }

    /// The file of the questions.
    private var questionsFile: URL {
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

    /// The names of every chunk waiting, in order.
    ///
    /// - Parameter root: The repository's folder.
    /// - Returns: The names.
    internal static func names(root: URL) -> [CategoryChunkName] {
        let waiting = root.appendingPathComponent(PipelineConstants.categoryWorkFolder)
        let files = (try? FileManager.default.contentsOfDirectory(atPath: waiting.path)) ?? []
        return files.compactMap { file in
            guard file.hasSuffix(PipelineConstants.questionsSuffix) else {
                return nil
            }
            return CategoryChunkName(
                String(file.dropLast(PipelineConstants.questionsSuffix.count)))
        }
        .sorted()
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
        let text = lines.enumerated().map { index, line in
            Self.line(of: line.question, number: index + 1) + "\n"
        }
        try SafeFile.write(Data(text.joined().utf8), to: linesFile)
        try SafeFile.write(Data(CategoryLines.text(of: lines).utf8), to: questionsFile)
    }

    /// The chunk's lines, the hidden ones among them.
    ///
    /// - Returns: The lines, in order.
    /// - Throws: `PipelineError.missingInput` when the chunk is not waiting.
    internal func lines() throws(PipelineError) -> [CategoryControl] {
        try CategoryLines.read(
            questionsFile, path: "\(PipelineConstants.categoryWorkFolder)/\(name)")
    }

    /// The answers of every part, joined in order; a line that is no answer is nil.
    ///
    /// - Returns: The answers.
    /// - Throws: `PipelineError.missingInput` when a part cannot be read.
    internal func answers() throws(PipelineError) -> [CategoryAnswerLine?] {
        var answers: [CategoryAnswerLine?] = []
        for part in parts {
            guard let data = FileManager.default.contents(atPath: part.path),
                let text = String(data: data, encoding: .utf8)
            else {
                throw .missingInput(part.path)
            }
            for line in text.split(whereSeparator: \.isNewline)
            where !line.allSatisfy(\.isWhitespace) {
                answers.append(
                    try? JSONDecoder().decode(CategoryAnswerLine.self, from: Data(line.utf8)))
            }
        }
        return answers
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
