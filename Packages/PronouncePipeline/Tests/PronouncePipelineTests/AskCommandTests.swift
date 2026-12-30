import Foundation
import Testing

@testable import PronouncePipeline

/// Tests of `ask` itself, its signals, its output, and its folder, and of `ask-batch` (REQ-GEN-12,
/// REQ-GEN-16, D-519).
///
/// One at a time, since a signal's handler belongs to the whole program.
@Suite(.serialized)
internal struct AskCommandTests {
    @Test(.timeLimit(.minutes(1)))
    internal func `REQ-GEN-12 interrupt and terminate are caught, not the program's end`() async {
        let (caught, signaled) = AsyncStream<Void>.makeStream()
        let signals = StopSignals { signaled.yield() }
        defer { signals.cancel() }
        var iterator = caught.makeAsyncIterator()
        for number in [SIGINT, SIGTERM] {
            kill(getpid(), number)
            #expect(await iterator.next() != nil)
        }
    }

    @Test
    internal func `REQ-GEN-12 a line of progress is in the file at once`() throws {
        let root = try TemporaryRoot()
        try root.write(Data(), to: "progress")
        let file = try FileHandle(forWritingTo: root.url.appendingPathComponent("progress"))
        AskCommand.say("missing-names/00001: 500 kept", to: file)
        #expect(root.text("progress") == "missing-names/00001: 500 kept\n")
        try file.close()
    }

    @Test
    internal func `REQ-GEN-12 a run removes its temporary folder`() async throws {
        let root = try TemporaryRoot()
        // A stand-in that says where it runs, and that the limit is reached.
        let event = #"{"type":"rate_limit_event","rate_limit_info":{"status":"rejected"}}"#
        try root.write(
            Data("#!/bin/sh\npwd > '\(root.url.path)/folder'\necho '\(event)'\n".utf8),
            to: "claude")
        let program = root.url.appendingPathComponent("claude").path
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: program)
        let folder = PipelineConstants.directFolder
        for name in [
            DirectList.missingNames.instructionsFile, DirectList.missingNames.hiddenFile,
        ] {
            let file = EvaluationTests.repository.appendingPathComponent("\(folder)/\(name)")
            try root.write(try Data(contentsOf: file), to: "\(folder)/\(name)")
        }
        try root.write(
            Data("Balgyn\tKazakhstan\n".utf8),
            to: "\(PipelineConstants.directListFolder)/missing-names.tsv")
        let command = try AskCommand.parse([
            "missing-names", "--program", program, "--root", root.url.path,
        ])
        try await command.run()
        let used = try #require(root.text("folder")).trimmingCharacters(in: .newlines)
        #expect(used.contains("pronounce-ask-"))
        #expect(!FileManager.default.fileExists(atPath: used))
    }

    @Test
    internal func `REQ-GEN-16 --estimate sends nothing`() async throws {
        let root = try TemporaryRoot()
        let folder = PipelineConstants.directFolder
        for name in [
            DirectList.missingNames.instructionsFile, DirectList.missingNames.hiddenFile,
        ] {
            let file = EvaluationTests.repository.appendingPathComponent("\(folder)/\(name)")
            try root.write(try Data(contentsOf: file), to: "\(folder)/\(name)")
        }
        let names = DirectStandIn.questions(1_200).map(\.row).joined(separator: "\n")
        try root.write(
            Data(names.utf8), to: "\(PipelineConstants.directListFolder)/missing-names.tsv")
        let server = BatchStandIn(looksNeeded: 1, making: [])
        let log = DirectRunLog()
        let command = try AskBatchCommand.parse([
            "missing-names", "--budget", "200", "--estimate", "--sign-in", "false", "--root",
            root.url.path,
        ])
        try await command.run(send: { try server.send($0) }, report: { log.add(report: $0) })
        #expect(log.last.hasPrefix("3 calls, at most $0.2"))
        #expect(server.batches.isEmpty && server.headers.isEmpty)
        #expect(throws: (any Error).self) {
            try AskBatchCommand.parse(["missing-names", "--budget", "0"])
        }
        #expect(throws: (any Error).self) { try AskBatchCommand.parse(["missing-names"]) }
    }
}
