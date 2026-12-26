import ArgumentParser
import Foundation
import PronounceFallback
import PronounceKit

/// `evaluate`: scores an engine's answers against the evaluation set and keeps them
/// (`05` §1, `08` §3, REQ-EVAL-3, REQ-EVAL-4).
internal struct EvaluateCommand: AsyncParsableCommand {
    /// The command's name and summary.
    internal static let configuration = CommandConfiguration(
        commandName: "evaluate",
        abstract: "Score answers against the evaluation set (data/eval/testset.jsonl).",
        discussion: """
            --engine small-model runs the bundled small model on this Mac. Apple's model's \
            answers are made on an iPhone (D-272): score them with --answers <file>.
            """
    )

    /// Today's date in UTC, as YYYY-MM-DD.
    internal static var today: String {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withFullDate]
        return formatter.string(from: Date())
    }

    /// The engine to run.
    @Option(help: "The engine to run on this Mac: small-model.")
    internal var engine: String?

    /// A file of answers made elsewhere.
    @Option(help: "A file of answers made elsewhere, one JSON line for each item.")
    internal var answers: String?

    /// A file of record lines, as the bulk generator writes them (D-295).
    @Option(help: "A file of record lines, one record a line, as the generator writes them.")
    internal var records: String?

    /// A dictionary source to score on its own (D-296).
    @Option(help: "A dictionary source to score from data/work/<code>.jsonl, such as cmudict.")
    internal var source: String?

    /// Whether the record lines answer the test before `world-names` (REQ-GEN-11).
    @Flag(help: "Score --records against the foreign names of data/eval/foreign-names.jsonl.")
    internal var foreign = false

    /// Scores full names.
    @Flag(help: "Score --records against the people of data/eval/foreign-people.jsonl.")
    internal var people = false

    /// The name to keep answers under.
    @Option(help: "The name to keep --answers or --records under; by default the file's name.")
    internal var name: String?

    /// The run's date, which names its folder.
    @Option(help: "The date that names the results folder, YYYY-MM-DD; by default today.")
    internal var date: String?

    /// The repository's folder.
    @Option(help: "The repository's folder.")
    internal var root = "."

    /// Why an engine is refused (D-272).
    ///
    /// - Parameter engine: The name given.
    /// - Returns: The message.
    internal static func refusal(_ engine: String) -> String {
        engine == AppleModelEngine.code.rawValue
            ? "Apple's model's answers for the evaluation are made on an iPhone (D-272); "
                + "score them with --answers <file>."
            : "No engine is called \(engine). This Mac runs: "
                + PipelineConstants.evaluationMacEngines.joined(separator: ", ") + "."
    }

    /// Checks that exactly one of `--engine`, `--answers`, `--records`, and `--source` is given,
    /// and that the override list is not scored (D-296).
    ///
    /// - Throws: A validation error naming the problem.
    internal func validate() throws {
        guard [engine, answers, source, records].count(where: { $0 != nil }) == 1 else {
            throw ValidationError("Give one of --engine, --answers, --records, and --source.")
        }
        guard !(foreign || people) || records != nil else {
            throw ValidationError("--foreign and --people need --records.")
        }
        if source == SourceCode.override.rawValue {
            // D-296: most override lines share their sources with the set.
            throw ValidationError("The override list is not scored (D-296).")
        }
        if let engine, !PipelineConstants.evaluationMacEngines.contains(engine) {
            throw ValidationError(Self.refusal(engine))
        }
    }

    /// Runs the evaluation and prints what was written.
    ///
    /// - Throws: `PipelineError` when it fails (REQ-PIPE-3).
    internal func run() async throws {
        let runner = EvaluationRunner(root: URL(fileURLWithPath: root), date: date ?? Self.today)
        let lines: [String]
        if let source {
            lines = try runner.evaluate(source: source)
        } else if let records, foreign || people {
            guard let data = FileManager.default.contents(atPath: records),
                let text = String(data: data, encoding: .utf8)
            else {
                throw PipelineError.missingInput(records)
            }
            let given = text.split(separator: "\n").map(String.init)
            let folder = URL(fileURLWithPath: root)
            lines =
                try people
                ? ForeignPeople(root: folder).score(given)
                : ForeignNames(root: folder).score(given)
        } else if let records {
            let file = URL(fileURLWithPath: records)
            lines = try runner.evaluate(
                recordLines: file, name: name ?? file.deletingPathExtension().lastPathComponent)
        } else if let answers {
            let file = URL(fileURLWithPath: answers)
            lines = try runner.evaluate(
                answers: file, name: name ?? file.deletingPathExtension().lastPathComponent)
        } else {
            let fallback = Fallback(engines: [SmallModelEngine()])
            lines = try await runner.evaluate(
                name: engine ?? SmallModelEngine.code.rawValue, fallback: fallback)
        }
        for line in lines {
            print(line)
        }
    }
}
