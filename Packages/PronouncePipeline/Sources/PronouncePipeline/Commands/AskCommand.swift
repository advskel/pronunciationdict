import ArgumentParser
import Foundation

/// `ask`: asks a list of names by direct calls of the model (REQ-GEN-12, D-502).
internal struct AskCommand: AsyncParsableCommand {
    /// The command's name and help.
    internal static let configuration = CommandConfiguration(
        commandName: "ask",
        abstract: "Ask a list of names by direct calls; save the answers in data/direct/.",
        discussion: """
            Reads data/work/direct/<list>.tsv, a name and the countries of its bearers a line, \
            and asks the names that have no saved answer. It stops at the end, after --chunks \
            calls' worth, or when --share of the week's limit is used, and goes on from there \
            the next time. A failed call is made again, and a chunk that stays bad is put aside \
            for the next run. An interrupt (Ctrl-C) waits for the calls under way; a second one \
            ends them.
            """
    )

    /// The list.
    @Argument(help: "The list: missing-names or known-people.")
    internal var list: String

    /// The most chunks.
    @Option(help: "The most chunks to ask, each one call of 500 names or 300 people.")
    internal var chunks: Int?

    /// The share of the week's limit at which to stop.
    @Option(help: "The used share of the week's limit, in percent, at which to stop.")
    internal var share = Int(PipelineConstants.directShare * 100)

    /// The calls at once.
    @Option(help: "How many calls run at once.")
    internal var atOnce = PipelineConstants.directCallsAtOnce

    /// Whether to ask those without an answer.
    @Flag(help: "Ask once more only the names that were asked before and have no answer.")
    internal var unanswered = false

    /// The program to call.
    @Option(help: "The program to call.")
    internal var program = "claude"

    /// The date for the log.
    @Option(help: "The date the log records, YYYY-MM-DD; by default today in UTC.")
    internal var date: String?

    /// The repository's folder.
    @Option(help: "The repository's folder.")
    internal var root = "."

    /// Writes a line of progress at once, also when the output goes to a file, which `print` would
    /// hold back (REQ-GEN-12, D-519).
    ///
    /// - Parameters:
    ///   - line: The line.
    ///   - output: Where it goes.
    internal static func say(_ line: String, to output: FileHandle) {
        // Without a reader the run still goes on, since its answers are in files.
        try? output.write(contentsOf: Data("\(line)\n".utf8))
    }

    /// Checks the options.
    ///
    /// - Throws: `ValidationError` for an unknown list or a number out of range.
    internal func validate() throws {
        guard DirectList(rawValue: list) != nil else {
            let known = DirectList.allCases.map(\.rawValue).joined(separator: " or ")
            throw ValidationError("The list is \(known).")
        }
        guard (1...100).contains(share), atOnce > 0, (chunks ?? 1) > 0 else {
            throw ValidationError("--share is 1 to 100, and --at-once and --chunks above 0.")
        }
    }

    /// Asks the list.
    ///
    /// - Throws: `PipelineError` when a file is missing or cannot be written.
    internal func run() async throws {
        guard let asked = DirectList(rawValue: list) else {
            return
        }
        let stop = DirectStop()
        let signals = StopSignals {
            Self.say(stop.interrupt(), to: .standardOutput)
        }
        defer { signals.cancel() }
        let folder = URL(fileURLWithPath: root)
        let empty = FileManager.default.temporaryDirectory
            .appendingPathComponent("pronounce-ask-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: empty, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: empty) }
        let call = ClaudeCall(program: program, folder: empty, stop: stop)
        let ask: DirectRunner.Call = { lines, instructions throws(PipelineError) in
            try await call.ask(lines, of: asked, instructions: instructions)
        }
        let runner = try DirectRunner(
            list: asked,
            root: folder,
            call: ask,
            date: date ?? EvaluateCommand.today,
            share: Double(share) / 100,
            callsAtOnce: atOnce,
            stop: stop
        ) { Self.say($0, to: .standardOutput) }
        let questions = DirectQuestion.list(
            try DirectRunner.text(
                "\(PipelineConstants.directListFolder)/\(asked.rawValue).tsv", root: folder))
        try await runner.run(questions, count: chunks, isLastAsking: unanswered)
    }
}
