import Foundation
import Testing

@testable import PronouncePipeline

/// Tests of the calls that API credits pay for, against a stand-in for the server (REQ-GEN-16,
/// P-GEN-15, D-532).
internal struct BatchDeskTests {
    /// What the stand-in's answer to one call costs: 9,000 tokens read and 18,000 written.
    private static let cost = 0.099

    /// A budget that no test but those of the budget reaches.
    private static let plenty = 100.0

    /// Runs the list of missing names.
    ///
    /// - Parameters:
    ///   - count: The names.
    ///   - root: The repository's folder.
    ///   - server: The server.
    ///   - budget: The budget, in dollars.
    ///   - stop: What may stop the run.
    /// - Returns: What the run said.
    /// - Throws: An error of the run.
    private static func run(
        _ count: Int,
        in root: URL,
        server: BatchStandIn,
        budget: Double = plenty,
        stop: DirectStop = DirectStop()
    ) async throws -> DirectRunLog {
        let log = DirectRunLog()
        let desk = try BatchDesk(
            server: BatchServer(credential: { .key("secret") }, send: { try server.send($0) }),
            ledger: BatchLedger(root: root),
            budget: budget,
            stop: stop,
            wait: { log.add(pause: $0) },
            report: { log.add(report: $0) }
        )
        let call = { @Sendable (lines: [String]) in
            BatchCall(lines, of: .missingNames, instructions: "Say the names.")
        }
        var runner = DirectRunner(
            list: .missingNames,
            answers: DirectAnswers(list: .missingNames, root: root),
            hidden: DirectStandIn.hidden(30),
            instructionsVersion: 8,
            date: "2026-12-29",
            share: nil,
            callsAtOnce: PipelineConstants.batchCallsAtOnce,
            stop: stop,
            ask: { await desk.ask(call($0)) },
            pause: { log.add(pause: $0) },
            report: { log.add(report: $0) }
        )
        runner.forget = { await desk.forget($0.map(call)) }
        try await runner.run(DirectStandIn.questions(count), count: nil, isLastAsking: false)
        return log
    }

    /// The dollars spent, as the files tell them.
    ///
    /// - Parameter root: The repository's folder.
    /// - Returns: The sum.
    /// - Throws: `PipelineError.unreadableFile`.
    private static func spent(in root: URL) throws -> Double {
        try BatchLedger(root: root).read().spent
    }

    @Test
    internal func `REQ-GEN-16 the first chunk goes alone, and the others once each after it`()
        async throws
    {
        let root = try TemporaryRoot()
        let server = BatchStandIn(looksNeeded: 3, making: [])
        let log = try await Self.run(2_500, in: root.url, server: server)
        #expect(server.batches[0].calls.count == 1)
        #expect(server.calls == 5)
        #expect(server.batches[0].calls[0].lines.count == 510)
        #expect(Set(try DirectStandIn.saved(in: root.url)).count == 2_500)
        #expect(log.last == "done")
        #expect(try abs(Self.spent(in: root.url) - 5 * Self.cost) < Self.cost / 100)
        let lines = try DirectAnswers(list: .missingNames, root: root.url).logLines()
        #expect(lines.allSatisfy { $0.usedShare == nil && $0.closeHidden == 10 })
        #expect(!log.reports.contains { $0.contains("used share") })
        #expect(server.headers["x-api-key"] == "secret")
        #expect(server.headers["Authorization"] == nil)
        let files = try FileManager.default.subpathsOfDirectory(atPath: root.url.path)
        #expect(files.count > 5)
        #expect(!files.contains { root.text($0)?.contains("secret") == true })
        #expect(!log.reports.contains { $0.contains("secret") })
    }

    @Test
    internal func `REQ-GEN-16 an answer paid for is taken by the next run, not asked again`()
        async throws
    {
        let root = try TemporaryRoot()
        let server = BatchStandIn(looksNeeded: 1, making: [])
        _ = try await Self.run(2_500, in: root.url, server: server)
        // As if the program had ended before it saved the last three files.
        let answers = DirectAnswers(list: .missingNames, root: root.url)
        let log = answers.folder.appendingPathComponent("log.jsonl")
        let kept = try String(contentsOf: log, encoding: .utf8).split(separator: "\n").prefix(2)
        try Data((kept.joined(separator: "\n") + "\n").utf8).write(to: log)
        for file in answers.files().dropFirst(2) {
            try FileManager.default.removeItem(at: file)
        }
        _ = try await Self.run(2_500, in: root.url, server: server)
        #expect(server.calls == 5)
        #expect(Set(try DirectStandIn.saved(in: root.url)).count == 2_500)
    }

    @Test
    internal func `REQ-GEN-16 an interrupt leaves the batch, whose answers the next run takes`()
        async throws
    {
        let root = try TemporaryRoot()
        let stop = DirectStop()
        let slow = BatchStandIn(looksNeeded: .max, making: [])
        async let ended = Self.run(400, in: root.url, server: slow, stop: stop)
        while slow.batches.isEmpty || slow.headers.isEmpty {
            await Task.yield()
        }
        _ = stop.interrupt()
        let first = try await ended
        #expect(first.last.contains("a signal asked for it"))
        #expect(try DirectStandIn.saved(in: root.url).isEmpty)
        let contents = try BatchLedger(root: root.url).read()
        #expect(contents.open.count + (contents.sending == nil ? 0 : 1) == 1)
        #expect(!first.reports.contains { $0.hasPrefix("put aside") })
        slow.end()
        let second = try await Self.run(400, in: root.url, server: slow)
        #expect(second.last == "done")
        #expect(slow.calls == 1)
        #expect(try DirectStandIn.saved(in: root.url).count == 400)
    }

    @Test
    internal func `P-GEN-15 nothing is sent that the budget has no room for`() async throws {
        let root = try TemporaryRoot()
        let server = BatchStandIn(looksNeeded: 1, making: [])
        // Room for three calls at the price each is taken to have.
        let log = try await Self.run(5_000, in: root.url, server: server, budget: 0.42)
        #expect(server.calls == 3)
        #expect(try Self.spent(in: root.url) <= 0.42)
        #expect(log.last.contains("the budget of $0.42 has no room for another call"))
        #expect(try DirectStandIn.saved(in: root.url).count == 1_500)
        // What earlier runs spent counts.
        let again = try await Self.run(5_000, in: root.url, server: server, budget: 0.42)
        #expect(server.calls == 3)
        #expect(again.last.contains("$0.30 spent"))
    }

    @Test(arguments: [(BatchStandIn.Making.lostAnswer, 1), (.lostRequest, 1)])
    internal func `REQ-GEN-16 a batch whose making had no answer is looked for before another`(
        making: BatchStandIn.Making, count: Int
    ) async throws {
        let root = try TemporaryRoot()
        let server = BatchStandIn(looksNeeded: 1, making: [making])
        let log = try await Self.run(400, in: root.url, server: server)
        #expect(server.batches.count == count)
        #expect(log.last == "done")
        #expect(try DirectStandIn.saved(in: root.url).count == 400)
        #expect(try BatchLedger(root: root.url).read().sending == nil)
    }

    @Test
    internal func `REQ-GEN-16 a refusal ends the run with the server's words`() async throws {
        let root = try TemporaryRoot()
        let server = BatchStandIn(looksNeeded: 1, making: [.refused])
        let log = try await Self.run(400, in: root.url, server: server)
        #expect(server.batches.isEmpty)
        #expect(log.last.contains("Your credit balance is too low"))
        #expect(try BatchLedger(root: root.url).read().sending == nil)
    }

    @Test
    internal func `REQ-GEN-16 a call that failed is made again, and costs nothing`() async throws {
        let root = try TemporaryRoot()
        let server = BatchStandIn { _ in nil }
        let log = try await Self.run(400, in: root.url, server: server)
        #expect(server.batches.count == 1 + PipelineConstants.directPauses.count)
        #expect(log.reports.contains { $0.contains("Internal server error") })
        #expect(try Self.spent(in: root.url) == 0)
        let good = BatchStandIn(looksNeeded: 1, making: [])
        _ = try await Self.run(400, in: root.url, server: good)
        #expect(try DirectStandIn.saved(in: root.url).count == 400)
    }

    @Test
    internal func `REQ-GEN-16 wrong answers are put aside and not taken again`() async throws {
        let root = try TemporaryRoot()
        let wrong = BatchStandIn { $0.map(DirectStandIn.wrong).joined(separator: "\n") }
        let first = try await Self.run(400, in: root.url, server: wrong)
        #expect(first.reports.contains { $0.contains("only 0 of 10 hidden names close") })
        #expect(try BatchLedger(root: root.url).read().replies.isEmpty)
        #expect(try Self.spent(in: root.url) > 0)
        _ = try await Self.run(400, in: root.url, server: wrong)
        #expect(wrong.calls == 2)
    }

    @Test
    internal func `REQ-GEN-16 of an answer written twice the last counts`() async throws {
        let root = try TemporaryRoot()
        let twice = BatchStandIn { lines in
            // The first time with a sound that no American says, the second without its end.
            (lines.map { DirectStandIn.answer($0).replacing("ˈbɑlɡən", with: "ˈbɑlɣən") }
                + lines.dropLast(3).map(DirectStandIn.answer)).joined(separator: "\n")
        }
        _ = try await Self.run(400, in: root.url, server: twice)
        // The three names without a valid answer are asked again, and no other; and not a third
        // time, since the very question was paid for.
        #expect(twice.batches.map { $0.calls.map(\.lines.count) } == [[410], [3]])
        let saved = try DirectStandIn.saved(in: root.url)
        #expect(saved.count == 400)
        #expect(saved.count { $0.contains("|ˈbɑlɡən|") } == 397)
        let line = """
            {"custom_id": "say-me-1", "result": {"type": "succeeded", "message": {"model": "m", \
            "stop_reason": "max_tokens", "content": [{"type": "text", "text": "A|b|||\\nC|d"}], \
            "usage": {"input_tokens": 1, "output_tokens": 1}}}}
            """
        let reply = try #require(try BatchResult.list(Data(line.utf8)).first).reply
        #expect(reply.isComplete)
        #expect(reply.lines == ["A|b|||"])
    }

    @Test
    internal func `REQ-GEN-16 refused chunks are asked once and do not stop the run`() async throws
    {
        let root = try TemporaryRoot()
        // The first seven chunks of ten: more in a row than would stop a run.
        let server = BatchStandIn { lines in
            lines.contains { $0 >= "Balfa" && $0.hasPrefix("Bal") }
                ? lines.map(DirectStandIn.answer).joined(separator: "\n") : BatchStandIn.refusal
        }
        let first = try await Self.run(5_000, in: root.url, server: server)
        #expect(first.last == "done")
        #expect(server.calls == 10)
        let saved = try DirectStandIn.saved(in: root.url).count
        #expect(saved < 2_500 && saved > 0)
        #expect(first.reports.contains { $0.contains("a filter of the model's refused it") })
        _ = try await Self.run(5_000, in: root.url, server: server)
        #expect(server.calls == 10)
    }

    @Test
    internal func `REQ-GEN-16 a call's name is the same for the same question alone`() {
        let call = BatchCall(["Balgyn"], of: .missingNames, instructions: "Say it.")
        let same = BatchCall(["Balgyn"], of: .missingNames, instructions: "Say it.")
        #expect(call.key == same.key)
        #expect(call.key.count <= 64)
        for other in [
            BatchCall(["Balgin"], of: .missingNames, instructions: "Say it."),
            BatchCall(["Balgyn"], of: .knownPeople, instructions: "Say it."),
            BatchCall(["Balgyn"], of: .missingNames, instructions: "Say it now."),
        ] {
            #expect(other.key != call.key)
        }
    }

    @Test
    internal func `REQ-GEN-16 without a key or a sign-in the owner is told what to do`() throws {
        for program in ["false", "no-such-program", "echo"] {
            // `echo` gives the arguments back, which are no token since they have spaces.
            let error = #expect(throws: BatchError.self) {
                try BatchAccount.signIn(program: program).credential()
            }
            #expect(error?.reason.contains("\(program) auth login") == true)
        }
        let error = #expect(throws: BatchError.self) {
            try BatchAccount.keychain(item: "say-me-no-such-item-\(UUID())").credential()
        }
        #expect(error?.reason.contains("add-generic-password") == true)
    }

    @Test
    internal func `REQ-GEN-16 a key and a sign-in each have their own headers`() {
        #expect(BatchCredential.key("a").headers == ["x-api-key": "a"])
        #expect(
            BatchCredential.token("b").headers == [
                "Authorization": "Bearer b",
                "anthropic-beta": PipelineConstants.batchSignInFeature,
            ])
    }
}
