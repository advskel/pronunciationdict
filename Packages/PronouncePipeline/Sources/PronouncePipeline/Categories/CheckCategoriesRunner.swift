import Foundation

/// Runs `check-categories <chunk>` (`05` §1, §4.1): judges a chunk's answers and saves an
/// accepted chunk with its log line, or discards a rejected chunk's answers (REQ-CAT-6).
internal struct CheckCategoriesRunner {
    /// The word before the version's number in the instructions.
    private static let versionWord = "Version"

    /// The repository's folder.
    internal let root: URL

    /// Checks one chunk.
    ///
    /// - Parameters:
    ///   - name: The chunk's name.
    ///   - date: The UTC date the log records.
    /// - Returns: The lines to print for an accepted chunk.
    /// - Throws: `PipelineError.badChunk` when the chunk is rejected (its answer parts are then
    ///   deleted), is already accepted, or has no answers; another `PipelineError` when a file
    ///   cannot be read or written.
    internal func run(_ name: CategoryChunkName, date: String) throws(PipelineError) -> [String] {
        let folder = root.appendingPathComponent(PipelineConstants.categoriesFolder)
        let saved = folder.appendingPathComponent("\(name).\(PipelineConstants.recordsExtension)")
        guard !FileManager.default.fileExists(atPath: saved.path) else {
            throw .badChunk("\(name) is already accepted.")
        }
        let chunk = CategoryChunk(name: name, root: root)
        let lines = try chunk.lines()
        guard !chunk.parts.isEmpty else {
            throw .badChunk("\(name) has no answer parts yet.")
        }
        let check = CategoryCheck(lines: lines, answers: try chunk.answers())
        let summary =
            "\(check.failures) of \(check.asked) lines failed, \(check.right) of "
            + "\(check.hidden) hidden lines right"
        guard check.isAccepted else {
            try chunk.removeParts()
            throw .badChunk(
                (["\(name) rejected (P-CAT-4): \(summary). Its answer parts were deleted."]
                    + check.wrong)
                    .joined(separator: "\n"))
        }
        let text =
            name.list == .spellings
            ? CategoryLines.text(of: check.spellings) : CategoryLines.text(of: check.topics)
        try SafeFile.write(Data(text.utf8), to: saved)
        let log = CategoryLogLine(
            chunk: name.description,
            model: PipelineConstants.generatorModel,
            effort: PipelineConstants.generatorEffort,
            instructions: try instructionsVersion(),
            date: date,
            asked: check.asked,
            kept: check.spellings.count + check.topics.count,
            hidden: check.hidden,
            right: check.right
        )
        let logFile = folder.appendingPathComponent(PipelineConstants.generatedLog)
        let old = FileManager.default.contents(atPath: logFile.path) ?? Data()
        try SafeFile.write(old + Data(CategoryLines.text(of: [log]).utf8), to: logFile)
        try chunk.removeAll()
        return ["\(name) accepted: \(summary); \(log.kept) answers saved."]
            + check.wrong.map { "hidden line wrong: \($0)" }
            + check.failed.map { "dropped, to be asked again: \($0)" }
    }

    /// The version of the category pass's instructions.
    ///
    /// - Returns: The number after "Version".
    /// - Throws: `PipelineError.missingInput` or `PipelineError.unreadableFile`.
    private func instructionsVersion() throws(PipelineError) -> Int {
        let path =
            "\(PipelineConstants.categoriesFolder)/\(PipelineConstants.generatorInstructions)"
        guard
            let data = FileManager.default.contents(atPath: root.appendingPathComponent(path).path),
            let text = String(data: data, encoding: .utf8)
        else {
            throw .missingInput(path)
        }
        let words = text.split { $0.isWhitespace || $0 == "," }
        guard let index = words.firstIndex(of: Substring(Self.versionWord)),
            words.indices.contains(index + 1), let version = Int(words[index + 1])
        else {
            throw .unreadableFile(file: path, reason: "no \"Version <number>\"")
        }
        return version
    }
}
