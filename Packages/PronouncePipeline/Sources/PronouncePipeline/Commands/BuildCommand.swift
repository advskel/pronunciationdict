import ArgumentParser
import Foundation

/// `build`: imports every source, merges, writes `App/Resources/dictionary.sqlite`, and writes
/// the report (`05` §1, REQ-OUT-1 to -4).
internal struct BuildCommand: ParsableCommand {
    /// The command's name and summary.
    internal static let configuration = CommandConfiguration(
        commandName: "build",
        abstract: "Build the dictionary and the report from data/raw/ and the override list."
    )

    /// The repository's folder.
    @Option(help: "The repository's folder.")
    internal var root = "."

    /// Builds and prints what was written.
    ///
    /// - Throws: `PipelineError` when the build fails; the old dictionary stays in place, also
    ///   when it is the report that cannot be written (REQ-PIPE-3, R1-48).
    internal func run() throws {
        for line in try BuildRunner(root: URL(fileURLWithPath: root)).run() {
            print(line)
        }
    }
}
