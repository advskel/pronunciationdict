import ArgumentParser
import Foundation
import Testing

@testable import PronouncePipeline

/// Tests of the tool's commands (`05` §1, REQ-PIPE-3).
internal struct PipelineToolTests {
    /// Parses a command line and runs it.
    ///
    /// - Parameter arguments: The arguments after the tool's name.
    /// - Throws: Whatever the command throws.
    private static func run(_ arguments: [String]) async throws {
        var command = try PipelineTool.parseAsRoot(arguments)
        if var asyncCommand = command as? any AsyncParsableCommand {
            try await asyncCommand.run()
        } else {
            try command.run()
        }
    }

    @Test
    internal func `REQ-PIPE-3 a command not built yet says so and fails`() async {
        let unbuilt = [
            ("build", "M7"), ("fixture", "M7"), ("report", "M7"), ("gaps", "M20"),
            ("check-generated", "M20"), ("evaluate", "M18"),
        ]
        for (command, milestone) in unbuilt {
            await #expect(throws: PipelineError.notBuilt(command: command, milestone: milestone)) {
                try await Self.run([command])
            }
        }
        #expect(
            PipelineError.notBuilt(command: "build", milestone: "M7").description
                == "`build` is not built yet; it comes in M7 (PLAN.md).")
    }

    @Test
    internal func `REQ-PIPE-3 check-generated takes the chunk it will check`() throws {
        let command = try PipelineTool.parseAsRoot(["check-generated", "chunk.jsonl"])
        #expect((command as? CheckGeneratedCommand)?.file == "chunk.jsonl")
    }

    @Test
    internal func `REQ-PIPE-3 the tool offers every command of 05 section 1`() {
        // A loop, not a key path: `compactMap(\.configuration.commandName)` crashes the
        // compiler (Swift 6.4.2).
        var names: [String] = []
        for command in PipelineTool.configuration.subcommands {
            names.append(command.configuration.commandName ?? "")
        }
        #expect(
            names == [
                "fetch", "import", "build", "fixture", "report", "gaps", "check-generated",
                "evaluate",
            ])
        #expect(PipelineTool.configuration.commandName == "pronounce-pipeline")
    }

    @Test
    internal func `REQ-PIPE-1 fetch downloads through its transport and import works offline`()
        async throws
    {
        let root = try TemporaryRoot()
        let body = Fixture.data("cmudict.dict")
        try root.writeManifest(["cmudict": ("cmudict.dict", body)])
        let fetch = try #require(
            try PipelineTool.parseAsRoot(["fetch", "cmudict", "--root", root.url.path])
                as? FetchCommand)
        try await fetch.run(
            transport: StubTransport(answers: ["https://example.org/cmudict.dict": body]))
        #expect(root.text("data/raw/cmudict/cmudict.dict") == String(bytes: body, encoding: .utf8))
        let all = try #require(
            try PipelineTool.parseAsRoot(["fetch", "--root", root.url.path]) as? FetchCommand)
        try await all.run(transport: StubTransport(answers: [:]))
        try await Self.run(["import", "cmudict", "--root", root.url.path])
        #expect(root.text("data/work/cmudict.jsonl") != nil)
    }

    @Test
    internal func `REQ-PIPE-3 every failure has a plain message`() {
        let errors: [PipelineError] = [
            .hashMismatch(file: "f", expected: "e", found: "x"),
            .downloadFailed(url: "u", reason: "r"), .missingInput("p"), .badManifest("r"),
            .unreadableFile(file: "f", reason: "r"), .unknownSource(code: "c", known: ["a", "b"]),
            .noImporter("c"), .writeFailed(path: "p", reason: "r"),
        ]
        #expect(
            errors.map(\.description) == [
                "f does not match the manifest: SHA-256 x, expected e. Nothing was saved.",
                "could not download u: r", "p is missing. Run `pronounce-pipeline fetch` first.",
                "the manifest is not valid: r", "cannot read f: r",
                "no source is called c. The manifest has: a, b.", "c has no importer yet.",
                "could not write p: r",
            ])
    }
}
