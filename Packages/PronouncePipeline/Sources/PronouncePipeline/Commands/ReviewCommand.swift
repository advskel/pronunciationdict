import ArgumentParser
import Foundation

/// `review <list>`: writes chunks of what an AI pass is to review (`05` §1, §4.2, REQ-REV-2).
internal struct ReviewCommand: ParsableCommand {
    /// The command's name and summary.
    internal static let configuration = CommandConfiguration(
        commandName: "review",
        abstract: "List what an AI pass is to review, in chunks to be answered.",
        discussion: """
            Lists the chunks waiting under data/work/review/, then writes --count new ones. With \
            --unanswered <chunk> it prints only the lines of a waiting chunk that no answer part \
            answers yet, after a line naming the next part.
            """
    )

    /// The list.
    @Argument(help: "The list: contexts, looks, natives, order, say, search, senses, or sounds.")
    internal var list: String

    /// How many new chunks to write.
    @Option(
        name: .customLong("count"),
        help: "How many new chunks to write; 0 lists the waiting ones only.")
    internal var newChunks = 1

    /// A waiting chunk whose unanswered lines to print.
    @Option(help: "A waiting chunk, such as senses-1, whose unanswered lines to print.")
    internal var unanswered: String?

    /// How many lines a new chunk asks; nil for the list's own number (P-REV-2, P-REV-10).
    @Option(help: "How many lines a new chunk asks; by default the list's own number.")
    internal var lines: Int?

    /// Whether each new line of `say` ends with our pronunciation (REQ-REV-7, M31's pilot).
    @Flag(help: "End each line of the list say with our pronunciation, to compare the two ways.")
    internal var shown = false

    /// The repository's folder.
    @Option(help: "The repository's folder.")
    internal var root = "."

    /// Checks the arguments.
    ///
    /// - Throws: A validation error for an unknown list, a negative count, or a name that is no
    ///   chunk's.
    internal func validate() throws {
        guard ReviewList(rawValue: list) != nil else {
            throw ValidationError("\(list) is not a list of the review, such as senses.")
        }
        guard newChunks >= 0 else {
            throw ValidationError("--count is 0 or more.")
        }
        guard lines.map({ $0 > 0 }) != false else {
            throw ValidationError("--lines is 1 or more.")
        }
        if let unanswered, ReviewChunkName(unanswered) == nil {
            throw ValidationError("\(unanswered) is not a chunk's name, such as senses-1.")
        }
    }

    /// Runs the command and prints what it did.
    ///
    /// - Throws: `PipelineError` when it fails (REQ-PIPE-3).
    internal func run() throws {
        let folder = URL(fileURLWithPath: root)
        var output: [String] = []
        if let unanswered, let name = ReviewChunkName(unanswered) {
            output = try name.list.lineType.unanswered(of: name, root: folder)
        } else if let asked = ReviewList(rawValue: list) {
            output = try asked.lineType.chunks(
                of: asked, count: newChunks, lines: lines, showsOurs: shown, root: folder)
        }
        for line in output {
            print(line)
        }
    }
}
