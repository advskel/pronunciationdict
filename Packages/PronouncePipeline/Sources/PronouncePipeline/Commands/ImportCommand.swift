import ArgumentParser
import Foundation

/// `import <source>`: converts one source into records in `data/work/` (`05` §1).
///
/// The records go to `data/work/<source>.jsonl`, with a log of rejected rows (REQ-IMP-1 to -3).
/// For a name list it reads the list and writes only the log.
internal struct ImportCommand: ParsableCommand {
    /// The command's name and summary.
    internal static let configuration = CommandConfiguration(
        commandName: "import",
        abstract: "Convert one source into records in data/work/, with a log of rejected rows."
    )

    /// The source to import.
    @Argument(help: "A source's code, as data/sources.json has it.")
    internal var source: String

    /// The repository's folder.
    @Option(help: "The repository's folder.")
    internal var root = "."

    /// Imports and prints the counts.
    ///
    /// - Throws: `PipelineError` when the source cannot be imported.
    internal func run() throws {
        for line in try ImportRunner(root: URL(fileURLWithPath: root)).run(source) {
            print(line)
        }
    }
}
