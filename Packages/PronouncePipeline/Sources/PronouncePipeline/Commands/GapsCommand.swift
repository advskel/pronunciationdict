import ArgumentParser
import Foundation

/// `gaps`: lists what the dictionary lacks, in chunks for the generator (`05` §1, `08` §2).
internal struct GapsCommand: AsyncParsableCommand {
    /// The command's name and summary.
    internal static let configuration = CommandConfiguration(
        commandName: "gaps",
        abstract: "List what the dictionary lacks, in chunks under data/work/gaps/.",
        discussion: """
            Lists the chunks waiting for answers, then writes --count new ones. With \
            --unanswered <chunk> it prints only the lines of a waiting chunk that no answer \
            part answers yet, after a line naming the next part (D-314). The list headwords \
            comes last, and only with its file, --headwords <file> (D-446).
            """
    )

    /// How many new chunks to write.
    @Option(
        name: .customLong("count"),
        help: "How many new chunks to write; 0 lists the waiting ones only.")
    internal var newChunks = 1

    /// A waiting chunk whose unanswered lines to print.
    @Option(help: "A waiting chunk, such as places-1, whose unanswered lines to print.")
    internal var unanswered: String?

    /// The file of headwords the dictionary lacks, outside the repository (D-446).
    @Option(
        help: """
            The file of headwords to ask after the other lists: spelling, kind, and group, \
            tab-separated, in the order to ask.
            """)
    internal var headwords: String?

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
        if let unanswered, ChunkName(unanswered) == nil {
            throw ValidationError("\(unanswered) is not a chunk's name, such as places-1.")
        }
    }

    /// Runs the command and prints what it did.
    ///
    /// - Throws: `PipelineError` when it fails (REQ-PIPE-3).
    internal func run() async throws {
        let folder = URL(fileURLWithPath: root)
        if let unanswered, let name = ChunkName(unanswered) {
            let chunk = PendingChunk(name: name, root: folder)
            print("# next part \(chunk.nextPartNumber)")
            for line in try chunk.unanswered() {
                print(line.text)
            }
            return
        }
        var runner = GapsRunner(root: folder)
        runner.headwords = headwords.map { URL(fileURLWithPath: $0) }
        for line in try await runner.run(count: newChunks) {
            print(line)
        }
    }
}
