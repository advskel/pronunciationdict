import ArgumentParser
import Foundation

/// `check-categories`: checks one chunk of the category pass and saves it when accepted (`05`
/// §1, §4.1, REQ-CAT-6).
internal struct CheckCategoriesCommand: ParsableCommand {
    /// The command's name and summary.
    internal static let configuration = CommandConfiguration(
        commandName: "check-categories",
        abstract: "Check one chunk of categories; save it in data/categories/ when accepted."
    )

    /// The chunk to check.
    @Argument(help: "The chunk to check, such as topics-1.")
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
        guard CategoryChunkName(chunk) != nil else {
            throw ValidationError("\(chunk) is not a chunk's name, such as topics-1.")
        }
    }

    /// Runs the check and prints its verdict.
    ///
    /// - Throws: `PipelineError` when it fails (REQ-PIPE-3), a rejected chunk included.
    internal func run() throws {
        guard let name = CategoryChunkName(chunk) else {
            return
        }
        let runner = CheckCategoriesRunner(root: URL(fileURLWithPath: root))
        for line in try runner.run(name, date: date ?? EvaluateCommand.today) {
            print(line)
        }
    }
}
