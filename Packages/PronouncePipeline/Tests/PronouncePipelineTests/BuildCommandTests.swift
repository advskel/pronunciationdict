import ArgumentParser
import Foundation
import PronounceStore
import Testing

@testable import PronouncePipeline

/// Tests of the `build` command as the tool runs it, in this process and in processes of its
/// own (`05` §1, REQ-PIPE-2, REQ-PIPE-3).
internal struct BuildCommandTests {
    /// An override entry whose eight original-language pronunciations have one text.
    ///
    /// Before D-136 the eight tied, and each process wrote them in the order of its own hash
    /// seed (R1-45).
    private static let tiedOverride: String = {
        let languages = ["sv", "nb", "da", "is", "nn", "fo", "de", "nl"]
        let originals = languages.map { language in
            #"{"ipa": "fjuːr", "lang": "\#(language)", "label": "original", "tags": []}"#
        }
        return #"{"spelling": "fjord", "kind": "word", "prons": ["#
            + #"{"ipa": "fjɔɹd", "lang": "en-US", "tags": []}, "#
            + originals.joined(separator: ", ") + "]}\n"
    }()

    @Test
    internal func `REQ-PIPE-2 two builds in two processes give the same bytes (R1-45)`() throws {
        let root = try BuildFixture.root(overrides: Self.tiedOverride)
        var builds: [Data] = []
        for _ in [1, 2] {
            let run = try BuiltTool.run(["build", "--root", root.url.path], in: root.url)
            #expect(run.status == 0, "\(run.output)")
            #expect(run.output.contains("App/Resources/dictionary.sqlite: "))
            builds.append(try Data(contentsOf: BuildFixture.dictionary(root)))
        }
        // A third build, in this process, with a third hash seed.
        _ = try BuildRunner(root: root.url).run()
        builds.append(try Data(contentsOf: BuildFixture.dictionary(root)))
        #expect(builds.count == 3)
        #expect(Set(builds).count == 1)
    }

    @Test
    internal func `REQ-PIPE-3 a failed command exits with a status that is not zero (R1-52)`()
        throws
    {
        let root = try TemporaryRoot()
        let report = try BuiltTool.run(["report", "--root", root.url.path], in: root.url)
        #expect(report.status != 0)
        #expect(report.output.contains("there is no report yet"))
        let build = try BuiltTool.run(["build", "--root", root.url.path], in: root.url)
        #expect(build.status != 0)
        #expect(build.output.contains("data/sources.json is missing."))
        #expect(!FileManager.default.fileExists(atPath: BuildFixture.dictionary(root).path))
    }

    @Test
    internal func `REQ-OUT-1 the build command builds the dictionary and the report (R1-52)`()
        throws
    {
        let root = try BuildFixture.root()
        var command = try PipelineTool.parseAsRoot(["build", "--root", root.url.path])
        #expect(command is BuildCommand)
        try command.run()
        #expect(try DictionaryCheck.problems(in: BuildFixture.dictionary(root)).isEmpty)
        #expect(try ReportCommand.text(root: root.url).hasPrefix("# Build report"))
        var report = try PipelineTool.parseAsRoot(["report", "--root", root.url.path])
        #expect(report is ReportCommand)
        try report.run()
    }
}
