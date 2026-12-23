import Foundation

/// Runs `check-review <chunk>` (`05` §1, §4.2): judges a chunk's answers and saves an accepted
/// chunk with its log line, or discards a rejected chunk's answers (REQ-REV-3).
internal struct CheckReviewRunner<Line: ReviewLine> {
    /// The repository's folder.
    internal let root: URL

    /// The effort the chunk was answered at, as the log records it (P-REV-1).
    internal var effort = PipelineConstants.reviewEffort

    /// Checks one chunk.
    ///
    /// - Parameters:
    ///   - name: The chunk's name.
    ///   - date: The UTC date the log records.
    /// - Returns: The lines to print for an accepted chunk.
    /// - Throws: `PipelineError.badChunk` when the chunk is rejected (its answer parts are then
    ///   deleted), is already accepted, or has no answers; another `PipelineError` when a file
    ///   cannot be read or written.
    internal func run(_ name: ReviewChunkName, date: String) throws(PipelineError) -> [String] {
        let folder = root.appendingPathComponent(PipelineConstants.reviewFolder)
        let saved = folder.appendingPathComponent("\(name).\(PipelineConstants.recordsExtension)")
        guard !FileManager.default.fileExists(atPath: saved.path) else {
            throw .badChunk("\(name) is already accepted.")
        }
        let chunk = ReviewChunk<Line>(name: name, root: root)
        let lines = try chunk.lines()
        guard !chunk.files.parts.isEmpty else {
            throw .badChunk("\(name) has no answer parts yet.")
        }
        let check = ReviewCheck(lines: lines, answers: try chunk.answers())
        let summary =
            "\(check.failures) of \(check.asked) lines failed, \(check.right) of "
            + "\(check.hidden) hidden lines right"
        guard check.isAccepted else {
            try chunk.files.removeParts()
            let verdict =
                "\(name) rejected (P-REV-4, P-REV-11): \(summary). Its answer parts were deleted."
            throw .badChunk(([verdict] + check.wrong).joined(separator: "\n"))
        }
        let log = CategoryLogLine(
            chunk: name.description,
            model: PipelineConstants.reviewModel,
            effort: effort,
            instructions: try InstructionsVersion.read(
                file: name.list.instructions, folder: PipelineConstants.reviewFolder, root: root),
            date: date,
            asked: check.asked,
            kept: check.kept.count,
            hidden: check.hidden,
            right: check.right
        )
        try SafeFile.write(Data(CategoryLines.text(of: check.kept).utf8), to: saved)
        if name.list.savesFingerprints {
            let seen = folder.appendingPathComponent(
                "\(name).\(PipelineConstants.reviewFingerprintsExtension)")
            try SafeFile.write(Data(check.fingerprints.map { $0 + "\n" }.joined().utf8), to: seen)
        }
        let logFile = folder.appendingPathComponent(PipelineConstants.generatedLog)
        let old = FileManager.default.contents(atPath: logFile.path) ?? Data()
        try SafeFile.write(old + Data(CategoryLines.text(of: [log]).utf8), to: logFile)
        try chunk.files.removeAll()
        return ["\(name) accepted: \(summary); \(log.kept) answers saved."]
            + check.wrong.map { "hidden line wrong: \($0)" }
            + check.failed.map { "dropped, to be asked again: \($0)" }
    }
}
