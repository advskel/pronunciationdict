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

    /// The effort of the subagent that answered it, which the log records: the one P-REV-1 gives
    /// the list, by default, and no other is taken.
    @Option(help: "The effort the chunk was answered at; only the list's own is taken.")
    internal var effort: String?

    /// The UTC date the log records, by default today.
    @Option(help: "The date the log records, YYYY-MM-DD; by default today in UTC.")
    internal var date: String?

    /// Checks the chunk's name and the effort (P-REV-1).
    ///
    /// - Throws: A validation error for a name that is no chunk's, or an effort that is not its
    ///   list's.
    internal func validate() throws {
        guard let name = ReviewChunkName(chunk) else {
            throw ValidationError("\(chunk) is not a chunk's name, such as senses-1.")
        }
        let own = PipelineConstants.reviewEffort(for: name.list)
        guard effort == nil || effort == own else {
            throw ValidationError(
                "\(name.list.rawValue) is answered at \(own) effort (P-REV-1); answer the chunk "
                    + "again at that effort.")
        }
    }

    /// Runs the check and prints its verdict.
    ///
    /// - Throws: `PipelineError` when it fails (REQ-PIPE-3), a rejected chunk included.
    internal func run() throws {
        guard let name = ReviewChunkName(chunk) else {
            return
        }
        let day = date ?? EvaluateCommand.today
        let lines = try name.list.lineType.checked(
            name,
            effort: PipelineConstants.reviewEffort(for: name.list),
            date: day,
            root: URL(fileURLWithPath: root)
        )
        for line in lines {
            print(line)
        }
    }
}
