import ArgumentParser
import Foundation

/// `ask-batch`: asks a list of names in batches that API credits pay for (REQ-GEN-16, D-532).
internal struct AskBatchCommand: AsyncParsableCommand {
    /// The command's name and help.
    internal static let configuration = CommandConfiguration(
        commandName: "ask-batch",
        abstract: "Ask a list of names in batches paid with API credits, at half the price.",
        discussion: """
            As `ask`, with the same instructions, hidden names, and checks, but through the \
            server's batches, signed in by `ant auth login`, or with an API key that --key-item \
            names in the Mac's keychain. The first chunk goes alone. --budget is the most that \
            all batches together may cost, those of earlier runs included. Batches and results \
            are kept in data/work/direct/batches/: an interrupt (Ctrl-C) ends the run and not the \
            batches, and the next run takes their answers. --estimate sends nothing.
            """
    )

    /// The list.
    @Argument(help: "The list: missing-names or known-people.")
    internal var list: String

    /// The budget.
    @Option(help: "The most that all batches together may cost, in dollars.")
    internal var budget: Double

    /// The most chunks.
    @Option(help: "The most chunks to ask, each one call of 500 names or 300 people.")
    internal var chunks: Int?

    /// The calls at once.
    @Option(help: "How many calls are under way at once.")
    internal var atOnce = PipelineConstants.batchCallsAtOnce

    /// Whether to ask those without an answer.
    @Flag(help: "Ask once more only the names that were asked before and have no answer.")
    internal var unanswered = false

    /// Whether only to say what the run would cost.
    @Flag(help: "Say how many calls are left and what they may cost, and send nothing.")
    internal var estimate = false

    /// The program that keeps the sign-in.
    @Option(help: "The program that keeps the sign-in.")
    internal var signIn = "ant"

    /// The keychain's item with an API key.
    @Option(help: "The item of the Mac's keychain that holds an API key, in place of a sign-in.")
    internal var keyItem: String?

    /// The date for the log.
    @Option(help: "The date the log records, YYYY-MM-DD; by default today in UTC.")
    internal var date: String?

    /// The repository's folder.
    @Option(help: "The repository's folder.")
    internal var root = "."

    /// Checks the options.
    ///
    /// - Throws: `ValidationError` for an unknown list or a number out of range.
    internal func validate() throws {
        guard DirectList(rawValue: list) != nil else {
            let known = DirectList.allCases.map(\.rawValue).joined(separator: " or ")
            throw ValidationError("The list is \(known).")
        }
        guard budget > 0, budget.isFinite, atOnce > 0, (chunks ?? 1) > 0 else {
            throw ValidationError("--budget, --at-once, and --chunks are above 0.")
        }
    }

    /// Asks the list.
    ///
    /// - Throws: `PipelineError` when a file is missing or cannot be written.
    internal func run() async throws {
        try await run(send: BatchServer.overNetwork) { AskCommand.say($0, to: .standardOutput) }
    }

    /// What sends the batches and keeps their results.
    ///
    /// - Parameters:
    ///   - send: Sends a request.
    ///   - stop: What stops the run from outside.
    ///   - report: Says what happened.
    /// - Returns: The desk.
    /// - Throws: `PipelineError` when the files of earlier batches cannot be read.
    private func desk(
        send: @escaping BatchServer.Send,
        stop: DirectStop,
        report: @escaping @Sendable (String) -> Void
    ) throws(PipelineError) -> BatchDesk {
        let account = keyItem.map(BatchAccount.keychain(item:)) ?? .signIn(program: signIn)
        return try BatchDesk(
            server: BatchServer(
                credential: { () throws(BatchError) in try account.credential() }, send: send),
            ledger: BatchLedger(root: URL(fileURLWithPath: root)),
            budget: budget,
            stop: stop,
            wait: { seconds in
                for _ in 0..<seconds where !stop.isInterrupted {
                    try? await Task.sleep(for: .seconds(1))
                }
            },
            report: report
        )
    }

    /// Asks the list.
    ///
    /// - Parameters:
    ///   - send: Sends a request; the tests' stand-in uses no network.
    ///   - report: Says what happened.
    /// - Throws: `PipelineError` when a file is missing or cannot be written.
    internal func run(
        send: @escaping BatchServer.Send, report: @escaping @Sendable (String) -> Void
    ) async throws {
        guard let asked = DirectList(rawValue: list) else {
            return
        }
        let stop = DirectStop()
        let signals = StopSignals {
            _ = stop.interrupt()
            report("stopping within a minute; the batches sent go on, and the next run takes them")
        }
        defer { signals.cancel() }
        let folder = URL(fileURLWithPath: root)
        let desk = try desk(send: send, stop: stop, report: report)
        let instructions = try DirectRunner.text(
            "\(PipelineConstants.directFolder)/\(asked.instructionsFile)", root: folder)
        var runner = try DirectRunner(
            list: asked,
            root: folder,
            call: { lines, instructions in
                await desk.ask(BatchCall(lines, of: asked, instructions: instructions))
            },
            date: date ?? EvaluateCommand.today,
            share: nil,
            callsAtOnce: atOnce,
            stop: stop,
            report: report
        )
        runner.forget = { calls in
            await desk.forget(calls.map { BatchCall($0, of: asked, instructions: instructions) })
        }
        let questions = DirectQuestion.list(
            try DirectRunner.text(
                "\(PipelineConstants.directListFolder)/\(asked.rawValue).tsv", root: folder))
        guard !estimate else {
            let calls = try runner.calls(questions, count: chunks, isLastAsking: unanswered)
                .map { BatchCall($0, of: asked, instructions: instructions).estimate }
            let whole = calls.reduce(0, +)
            report("\(calls.count) calls, at most \(BatchDesk.text(whole)) without second askings")
            return
        }
        try await runner.run(questions, count: chunks, isLastAsking: unanswered)
    }
}
