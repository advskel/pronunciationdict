import ArgumentParser
import Foundation

/// `review-evidence`: joins the evidence about the descriptions the AI wrote, and lists what is
/// still to be asked about them (`05` §1, §4.2, REQ-REV-8, REQ-REV-9).
internal struct ReviewEvidenceCommand: AsyncParsableCommand {
    /// The command's name and summary.
    internal static let configuration = CommandConfiguration(
        commandName: "review-evidence",
        abstract: "Join what Wikipedia and Wiktionary say about the descriptions the AI wrote.",
        discussion: """
            Run it after `fetch evidence` and a build. It writes the lines that `review contexts` \
            and `review search` ask, and Wiktionary's definitions of the split words.
            """
    )

    /// The repository's folder.
    @Option(help: "The repository's folder.")
    internal var root = "."

    /// Joins the evidence and prints what was written.
    ///
    /// - Throws: `PipelineError` when it fails (REQ-PIPE-3).
    internal func run() async throws {
        for line in try await ReviewEvidenceRunner(root: URL(fileURLWithPath: root)).run() {
            print(line)
        }
    }
}
