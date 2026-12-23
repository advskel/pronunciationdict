import ArgumentParser
import Foundation

/// `check-review`: checks one chunk of the AI review and saves it when accepted (`05`
/// §1, §4.2, REQ-REV-3).
internal struct CheckReviewCommand: ParsableCommand {
    /// The command's name and summary.
    internal static let configuration = CommandConfiguration(
        commandName: "check-review",
        abstract: "Check one chunk of the review; save it in data/review/ when accepted."
    )

    /// The chunk to check.
    @Argument(help: "The chunk to check, such as senses-1.")
    internal var chunk: String

    /// The repository's folder.
    @Option(help: "The repository's folder.")
    internal var root = "."

    /// The effort of the subagent that answered it, which the log records (P-REV-1).
    @Option(help: "The effort the chunk was answered at, for the log.")
    internal var effort = PipelineConstants.reviewEffort

    /// The UTC date the log records, by default today.
    @Option(help: "The date the log records, YYYY-MM-DD; by default today in UTC.")
    internal var date: String?

    /// Checks the chunk's name.
    ///
    /// - Throws: A validation error for a name that is no chunk's.
    internal func validate() throws {
        guard ReviewChunkName(chunk) != nil else {
            throw ValidationError("\(chunk) is not a chunk's name, such as senses-1.")
        }
    }

    /// Runs the check and prints its verdict.
    ///
    /// - Throws: `PipelineError` when it fails (REQ-PIPE-3), a rejected chunk included.
    internal func run() throws {
        guard let name = ReviewChunkName(chunk) else {
            return
        }
        try check(name, as: name.list.lineType)
    }

    /// Checks a chunk and prints the verdict.
    ///
    /// - Parameters:
    ///   - name: The chunk's name.
    ///   - _: Its list's type of line.
    /// - Throws: `PipelineError` when the chunk is rejected or a file fails.
    private func check<Line: ReviewLine>(_ name: ReviewChunkName, as _: Line.Type) throws {
        var runner = CheckReviewRunner<Line>(root: URL(fileURLWithPath: root))
        runner.effort = effort
        for line in try runner.run(name, date: date ?? EvaluateCommand.today) {
            print(line)
        }
    }
}
