import Foundation
import PronounceKit

/// Runs `check-generated <chunk>` (`05` §1): joins the chunk's answer parts, checks them, and
/// saves an accepted chunk with its log line, or discards a rejected chunk's answers (REQ-GEN-4,
/// REQ-GEN-5, D-314, D-318, D-323).
internal struct CheckGeneratedRunner {
    /// The repository's folder.
    internal let root: URL

    /// Checks one chunk.
    ///
    /// - Parameters:
    ///   - name: The chunk's name.
    ///   - date: The UTC date the log records.
    /// - Returns: The lines to print for an accepted chunk.
    /// - Throws: `PipelineError.badChunk` when the chunk is rejected (its answer parts are then
    ///   deleted), is already accepted, has not P-GEN-3 canaries, or has no answers; another
    ///   `PipelineError` when a file cannot be read or written.
    internal func run(_ name: ChunkName, date: String) throws(PipelineError) -> [String] {
        let folder = root.appendingPathComponent(PipelineConstants.generatedFolder)
        let saved = folder.appendingPathComponent("\(name).\(PipelineConstants.recordsExtension)")
        guard !FileManager.default.fileExists(atPath: saved.path) else {
            throw .badChunk("\(name) is already accepted.")
        }
        let chunk = PendingChunk(name: name, root: root)
        let lines = try chunk.lines()
        let canaries = try chunk.canaries()
        // REQ-GEN-2, P-GEN-3: a chunk is judged only with its full number of canaries.
        guard canaries.count == PipelineConstants.canariesPerChunk else {
            throw .badChunk(
                "\(name) has \(canaries.count) canaries, not P-GEN-3's "
                    + "\(PipelineConstants.canariesPerChunk); write it again with gaps.")
        }
        guard !chunk.parts.isEmpty else {
            throw .badChunk("\(name) has no answer parts yet.")
        }
        let check = ChunkCheck(
            lines: lines, canaries: canaries, answers: try chunk.answers(), list: name.list)
        let summary =
            "\(check.failures) of \(check.asked) lines failed, "
            + "\(check.closeCanaries) of \(canaries.count) canaries close"
        guard check.isAccepted else {
            // REQ-GEN-4: a rejected chunk is discarded and generated again.
            try chunk.removeParts()
            throw .badChunk(
                "\(name) rejected (P-GEN-4): \(summary). Its answer parts were deleted; "
                    + "generate it again.")
        }
        let instructions = try GeneratorInstructions.read(root: root)
        try SafeFile.write(Data(RecordFile.write(check.kept).utf8), to: saved)
        let log = GeneratedLogLine(
            chunk: name.description,
            model: PipelineConstants.generatorModel,
            effort: PipelineConstants.generatorEffort,
            instructions: instructions.version,
            date: date,
            asked: check.asked,
            kept: check.kept.count,
            dropped: check.failed.count,
            canaries: canaries.count,
            closeCanaries: check.closeCanaries)
        try append(log, to: folder.appendingPathComponent(PipelineConstants.generatedLog))
        try chunk.removeAll()
        return [
            "\(name) accepted: \(summary); \(check.kept.count) records saved in "
                + "\(PipelineConstants.generatedFolder)/\(name)."
                + PipelineConstants.recordsExtension
        ] + check.failed.map { "dropped, back to gaps: \($0.text)" }
    }

    /// Appends a line to the log.
    ///
    /// - Parameters:
    ///   - line: The line.
    ///   - url: The log.
    /// - Throws: `PipelineError.writeFailed`.
    private func append(_ line: GeneratedLogLine, to url: URL) throws(PipelineError) {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        guard let encoded = try? encoder.encode(line) else {
            throw .writeFailed(path: url.path, reason: "cannot encode the log line")
        }
        let old = FileManager.default.contents(atPath: url.path) ?? Data()
        try SafeFile.write(old + encoded + Data("\n".utf8), to: url)
    }
}
