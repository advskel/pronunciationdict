import ArgumentParser
import Foundation

/// `check-generated`: checks one chunk of AI answers and saves it when accepted (`05` §1,
/// `08` §2, REQ-GEN-4, REQ-GEN-5).
internal struct CheckGeneratedCommand: ParsableCommand {
    /// The command's name and summary.
    internal static let configuration = CommandConfiguration(
        commandName: "check-generated",
        abstract: "Check one chunk of AI answers; save it in data/generated/ when accepted."
    )

    /// The chunk to check.
    @Argument(help: "The chunk to check, such as places-1.")
    internal var chunk: String

    /// The repository's folder.
    @Option(help: "The repository's folder.")
    internal var root = "."

    /// The UTC date the log records, by default today.
    @Option(help: "The date the log records, YYYY-MM-DD; by default today in UTC.")
    internal var date: String?

    /// Checks the chunk's name.
    ///
    /// - Throws: A validation error for a name that is no chunk's.
    internal func validate() throws {
        guard ChunkName(chunk) != nil else {
            throw ValidationError("\(chunk) is not a chunk's name, such as places-1.")
        }
    }

    /// Runs the check and prints its verdict.
    ///
    /// - Throws: `PipelineError` when it fails (REQ-PIPE-3), a rejected chunk included: its
    ///   message is printed and the tool exits with a failure, which `/generate` reads.
    internal func run() throws {
        guard let name = ChunkName(chunk) else {
            return
        }
        let runner = CheckGeneratedRunner(root: URL(fileURLWithPath: root))
        for line in try runner.run(name, date: date ?? EvaluateCommand.today) {
            print(line)
        }
    }
}
