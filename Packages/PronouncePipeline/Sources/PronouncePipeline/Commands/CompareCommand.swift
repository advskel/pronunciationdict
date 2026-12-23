import ArgumentParser
import Foundation

/// `compare`: measures our pronunciations against the owner's private reference dictionaries
/// (`05` §1, `08` §3, REQ-EVAL-7).
internal struct CompareCommand: AsyncParsableCommand {
    /// The command's name and summary.
    internal static let configuration = CommandConfiguration(
        commandName: "compare",
        abstract: "Measure our pronunciations against the owner's private references.",
        discussion: """
            Prints totals only. The words both references say otherwise, and the headwords the \
            dictionary lacks, are written into the private folder, which stands outside the \
            repository and holds each reference with its table beside it.
            """
    )

    /// The private folder.
    @Option(help: "The folder of the references and their tables, outside the repository.")
    internal var reference: String

    /// Whether to keep the totals.
    @Flag(help: "Keep the totals as data/eval/results/<date>/reference.md.")
    internal var save = false

    /// The run's date, which names its folder.
    @Option(help: "The date that names the results folder, YYYY-MM-DD; by default today, in UTC.")
    internal var date: String?

    /// The repository's folder.
    @Option(help: "The repository's folder.")
    internal var root = "."

    /// Runs the comparison and prints its totals.
    ///
    /// - Throws: `PipelineError` when it fails (REQ-PIPE-3).
    internal func run() async throws {
        let runner = CompareRunner(
            root: URL(fileURLWithPath: root),
            reference: URL(fileURLWithPath: reference),
            date: date ?? EvaluateCommand.today
        )
        for line in try await runner.run(saves: save) {
            print(line)
        }
    }
}
