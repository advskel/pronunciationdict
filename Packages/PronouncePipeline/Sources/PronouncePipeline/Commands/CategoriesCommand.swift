import ArgumentParser
import Foundation

/// `categories`: writes chunks of the spellings and topics whose kind an AI pass is to give
/// (`05` §1, §4.1, REQ-CAT-6).
internal struct CategoriesCommand: ParsableCommand {
    /// The command's name and summary.
    internal static let configuration = CommandConfiguration(
        commandName: "categories",
        abstract: "List what the last build has no category for, in chunks to be answered.",
        discussion: """
            Lists the chunks waiting under data/work/categories/, then writes --count new ones. \
            With --unanswered <chunk> it prints only the lines of a waiting chunk that no answer \
            part answers yet, after a line naming the next part.
            """
    )

    /// How many new chunks to write.
    @Option(
        name: .customLong("count"),
        help: "How many new chunks to write; 0 lists the waiting ones only.")
    internal var newChunks = 1

    /// A waiting chunk whose unanswered lines to print.
    @Option(help: "A waiting chunk, such as topics-1, whose unanswered lines to print.")
    internal var unanswered: String?

    /// The repository's folder.
    @Option(help: "The repository's folder.")
    internal var root = "."

    /// Checks the arguments.
    ///
    /// - Throws: A validation error for a negative count or a name that is no chunk's.
    internal func validate() throws {
        guard newChunks >= 0 else {
            throw ValidationError("--count is 0 or more.")
        }
        if let unanswered, CategoryChunkName(unanswered) == nil {
            throw ValidationError("\(unanswered) is not a chunk's name, such as topics-1.")
        }
    }

    /// Runs the command and prints what it did.
    ///
    /// - Throws: `PipelineError` when it fails (REQ-PIPE-3).
    internal func run() throws {
        let folder = URL(fileURLWithPath: root)
        if let unanswered, let name = CategoryChunkName(unanswered) {
            let chunk = CategoryChunk(name: name, root: folder)
            print("# next part \(chunk.nextPartNumber)")
            for line in try chunk.unanswered() {
                print(line)
            }
            return
        }
        for line in try CategoriesRunner(root: folder).run(count: newChunks) {
            print(line)
        }
    }
}
