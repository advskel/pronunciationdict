import ArgumentParser
import Foundation
import Testing

@testable import PronouncePipeline

/// Tests of the tool's commands (`05` §1, REQ-PIPE-3).
internal struct PipelineToolTests {
    /// The package's folder, which holds `Package.swift` and `Sources/`.
    private static let packageFolder = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .deletingLastPathComponent()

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
    internal func `REQ-PIPE-3 check-generated takes the chunk it will check`() throws {
        let command = try PipelineTool.parseAsRoot(["check-generated", "places-1"])
        #expect((command as? CheckGeneratedCommand)?.chunk == "places-1")
        #expect(throws: (any Error).self) {
            _ = try PipelineTool.parseAsRoot(["check-generated", "chunk.jsonl"])
        }
        #expect(throws: (any Error).self) {
            _ = try PipelineTool.parseAsRoot(["gaps", "--unanswered", "places"])
        }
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
                "fetch", "import", "build", "fixture", "report", "categories", "check-categories",
                "review", "check-review", "review-evidence", "ask", "ask-batch", "list-names",
                "gaps",
                "check-generated", "evaluate", "compare",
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
            transport: StubTransport(answers: ["https://example.org/cmudict.dict": body]),
            pause: RecordedPause(),
            date: "2026-12-16"
        )
        #expect(root.text("data/raw/cmudict/cmudict.dict") == String(bytes: body, encoding: .utf8))
        let all = try #require(
            try PipelineTool.parseAsRoot(["fetch", "--root", root.url.path]) as? FetchCommand)
        try await all.run(
            transport: StubTransport(answers: [:]), pause: RecordedPause(), date: "2026-12-16")
        try await Self.run(["import", "cmudict", "--root", root.url.path])
        #expect(root.text("data/work/cmudict.jsonl") != nil)
    }

    @Test
    internal func `REQ-PIPE-3 every failure has a plain message`() {
        let errors: [PipelineError] = [
            .hashMismatch(file: "f", expected: "e", found: "x"),
            .downloadFailed(url: "u", reason: "r"), .missingInput("data/raw/p"), .badManifest("r"),
            .unreadableFile(file: "f", reason: "r"), .unknownSource(code: "c", known: ["a", "b"]),
            .noImporter("c"), .writeFailed(path: "p", reason: "r"),
        ]
        #expect(
            errors.map(\.description) == [
                "f does not match the manifest: SHA-256 x, expected e. Nothing was saved.",
                "could not download u: r",
                "data/raw/p is missing. Run `pronounce-pipeline fetch` first.",
                "the manifest is not valid: r", "cannot read f: r",
                "no source is called c. The manifest has: a, b.", "c has no importer yet.",
                "could not write p: r",
            ])
    }

    @Test
    internal func `D-95 swift-argument-parser stays on its 1.8 line, with 1.8.2 resolved`() throws {
        let package = try String(
            contentsOf: Self.packageFolder.appendingPathComponent("Package.swift"), encoding: .utf8)
        #expect(
            package.contains(
                #".package(url: "https://github.com/apple/swift-argument-parser.git", "#
                    + #""1.8.2"..<"1.9.0")"#))
        let resolved = try Data(
            contentsOf: Self.packageFolder.appendingPathComponent("Package.resolved"))
        let object = try JSONSerialization.jsonObject(with: resolved) as? [String: Any]
        let pins = try #require(object?["pins"] as? [[String: Any]])
        let parser = try #require(
            pins.first { $0["identity"] as? String == "swift-argument-parser" })
        #expect((parser["state"] as? [String: Any])?["version"] as? String == "1.8.2")
    }

    @Test
    internal func `REQ-PIPE-4 the pipeline has no folding, IPA, or schema code of its own`()
        throws
    {
        // What PronounceKit and PronounceStore do instead: Unicode folding, SQL, and GRDB.
        let forbidden = [
            "import GRDB", "CREATE TABLE", "SELECT ", "INSERT INTO", ".folding(",
            "applyingTransform", "CanonicalMapping", "StringTransform",
        ]
        let sources = Self.packageFolder.appendingPathComponent("Sources")
        let files = try #require(FileManager.default.enumerator(atPath: sources.path))
        var read = 0
        for case let path as String in files where path.hasSuffix(".swift") {
            let text = try String(
                contentsOf: sources.appendingPathComponent(path), encoding: .utf8)
            read += 1
            // This file asks Wikidata in SPARQL, whose queries begin as SQL's do (REQ-SRC-5).
            let isSPARQL = path.hasSuffix("/WikidataPeopleCrawler.swift")
            for pattern in forbidden where !(isSPARQL && pattern == "SELECT ") {
                #expect(!text.contains(pattern), "\(path) has \(pattern)")
            }
        }
        #expect(read > 0)
    }
}
