import Foundation
import PronounceFallback
import PronounceKit

/// Runs `evaluate`: gets an engine's answers for every item, keeps them under
/// `data/eval/results/<date>/`, and rewrites that folder's report (REQ-EVAL-3, REQ-EVAL-4).
///
/// Works offline (REQ-PIPE-1).
internal struct EvaluationRunner {
    /// The extension of an answers file.
    private static let answersExtension = "jsonl"

    /// The extension of a per-item table.
    private static let itemsExtension = "tsv"

    /// The report's file name.
    private static let reportName = "report.md"

    /// The repository's folder.
    internal let root: URL

    /// The date of the run, YYYY-MM-DD, which names its folder.
    internal let date: String

    /// The folder of this run's results.
    internal var folder: URL {
        root.appendingPathComponent(PipelineConstants.evaluationResultsFolder)
            .appendingPathComponent(date)
    }

    /// Asks an engine about every item and keeps its answers (REQ-EVAL-2, REQ-FB-10).
    ///
    /// Each item's spelling is asked, as a user types it; the engine and the checks are those
    /// that ship, and a query over P-FB-1 goes to no engine.
    ///
    /// - Parameters:
    ///   - name: The engine's name, which names its files.
    ///   - fallback: The engine, through the fallback that ships.
    /// - Returns: The lines to print.
    /// - Throws: `PipelineError` when the set cannot be read or a file written.
    internal func evaluate(name: String, fallback: Fallback) async throws(PipelineError)
        -> [String]
    {
        let items = try EvaluationSet.read(root: root)
        var lines: [String] = []
        for item in items {
            let answers = await fallback.answers(for: item.record.spelling)
            let records = answers.first?.records.map(RecordWriter.line(for:)) ?? []
            lines.append(EvaluationAnswers.line(for: item.key, records: records))
        }
        let answers = lines.joined(separator: "\n") + "\n"
        try write(answers, name: name + "." + Self.answersExtension)
        return try score(items: items)
    }

    /// Keeps answers made elsewhere and scores them (REQ-EVAL-4, D-272).
    ///
    /// - Parameters:
    ///   - file: The answers file.
    ///   - name: The name to keep them under.
    /// - Returns: The lines to print.
    /// - Throws: `PipelineError` when a file cannot be read or written, or a line names no
    ///   item.
    internal func evaluate(answers file: URL, name: String) throws(PipelineError) -> [String] {
        let items = try EvaluationSet.read(root: root)
        guard let data = FileManager.default.contents(atPath: file.path),
            let text = String(data: data, encoding: .utf8)
        else {
            throw .missingInput(file.path)
        }
        _ = try EvaluationAnswers.read(text, file: file.path)
        try write(text, name: name + "." + Self.answersExtension)
        return try score(items: items)
    }

    /// Scores every answers file of the folder, writing each one's per-item table and the
    /// report.
    ///
    /// - Parameter items: The evaluation set.
    /// - Returns: The lines to print.
    /// - Throws: `PipelineError` when a file cannot be read or written.
    private func score(items: [EvaluationItem]) throws(PipelineError) -> [String] {
        let names = (try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []
        let answerFiles = names.filter { $0.hasSuffix("." + Self.answersExtension) }
            .sorted { $0.precedesInCodePoints($1) }
        var engines: [(name: String, outcomes: [EvaluationOutcome])] = []
        for file in answerFiles {
            let path = folder.appendingPathComponent(file).path
            guard let data = FileManager.default.contents(atPath: path),
                let text = String(data: data, encoding: .utf8)
            else {
                throw .unreadableFile(file: path, reason: "not UTF-8")
            }
            let answers = try EvaluationAnswers.read(text, file: path)
            let outcomes = items.map { EvaluationOutcome(item: $0, answer: answers[$0.key] ?? []) }
            let name = String(file.dropLast(Self.answersExtension.count + 1))
            try write(EvaluationReport.items(outcomes), name: name + "." + Self.itemsExtension)
            engines.append((name, outcomes))
        }
        try write(EvaluationReport.markdown(date: date, engines: engines), name: Self.reportName)
        return ["Wrote \(PipelineConstants.evaluationResultsFolder)/\(date)/\(Self.reportName)"]
            + engines.map { name, outcomes in
                let exact = outcomes.count { $0.score?.isExact == true }
                return "\(name): \(exact) of \(outcomes.count) exact"
            }
    }

    /// Writes a file of the folder.
    ///
    /// - Parameters:
    ///   - text: The text.
    ///   - name: The file's name.
    /// - Throws: `PipelineError.writeFailed` when it cannot be written.
    private func write(_ text: String, name: String) throws(PipelineError) {
        let url = folder.appendingPathComponent(name)
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try Data(text.utf8).write(to: url, options: .atomic)
        } catch {
            throw .writeFailed(path: url.path, reason: error.localizedDescription)
        }
    }
}
