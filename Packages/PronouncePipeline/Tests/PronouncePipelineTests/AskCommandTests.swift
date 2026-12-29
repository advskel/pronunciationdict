import Foundation
import Testing

@testable import PronouncePipeline

/// Tests of `ask` itself: its signals, its output, and its folder (REQ-GEN-12, D-519).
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
}
