import Foundation
import PronounceKit
import PronounceStore
import Testing

@testable import PronouncePipeline

/// Tests of `build` and `report` (`05` §1, REQ-OUT-1 to -4, REQ-PIPE-2, REQ-PIPE-3).
internal struct BuildRunnerTests {
    /// A repository with every input a build reads: CMUdict, both name lists, the word list, the
    /// three test lists, and an empty override list.
    ///
    /// - Parameter overrides: The override list's text; when it has lines, the manifest lists the
    ///   override list too (D-117).
    /// - Returns: The repository.
    /// - Throws: An error when a file cannot be written.
    private static func root(overrides: String = "") throws -> TemporaryRoot {
        let root = try TemporaryRoot()
        let words = TestFiles.gzip(
            TestFiles.wordfreq([["lead"], ["because", "abbott"]]), name: nil)
        let surnames = "name,rank,count\nABBOTT,1,10\nSMITH,2,9\n"
        let given = "\"year\",\"name\",\"percent\",\"sex\"\n1880,\"John\",0.1,\"boy\"\n"
        let cities = "ID,STATE_CODE,CITY\n1,MA,\"Lead Abbott\"\n2,AK,Adak\n"
        var files: [String: (name: String, data: Data)] = [
            "cmudict": ("cmudict.dict", Fixture.data("cmudict.dict")),
            "census_last_names": ("l.xlsx", Fixture.data("first-names.xlsx")),
            "census_first_names": ("f.xlsx", Fixture.data("first-names.xlsx")),
            "word_frequency": ("w.gz", words),
            "test_surnames": ("s.csv", Data(surnames.utf8)),
            "test_given_names": ("g.csv", Data(given.utf8)),
            "test_cities": ("c.csv", Data(cities.utf8)),
        ]
        if !overrides.isEmpty {
            files["override"] = ("", Data())
        }
        try root.writeManifest(files)
        for (code, file) in files where !file.name.isEmpty {
            try root.write(file.data, to: "data/raw/\(code)/\(file.name)")
        }
        try root.write(Data(overrides.utf8), to: "data/overrides.jsonl")
        return root
    }

    /// The built dictionary's address.
    ///
    /// - Parameter root: The repository.
    /// - Returns: The address.
    private static func dictionary(_ root: TemporaryRoot) -> URL {
        root.url.appendingPathComponent(PipelineConstants.dictionaryPath)
    }

    @Test
    internal func `REQ-PIPE-2 two builds give the same bytes`() throws {
        let root = try Self.root()
        let lines = try BuildRunner(root: root.url).run()
        #expect(lines.first?.hasPrefix("App/Resources/dictionary.sqlite: ") == true)
        let first = try Data(contentsOf: Self.dictionary(root))
        _ = try BuildRunner(root: root.url).run()
        #expect(try Data(contentsOf: Self.dictionary(root)) == first)
        #expect(try DictionaryCheck.problems(in: Self.dictionary(root)).isEmpty)
    }

    @Test
    internal func `REQ-OUT-1 a failed check leaves the old file and fails`() throws {
        let root = try Self.root()
        _ = try BuildRunner(root: root.url).run()
        let old = try Data(contentsOf: Self.dictionary(root))
        var runner = BuildRunner(root: root.url)
        runner.sizeLimit = 1
        #expect {
            try runner.run()
        } throws: { error in
            guard case PipelineError.checkFailed(let problems) = error else {
                return false
            }
            return problems.contains { $0.contains("P-DEV-5") }
                && (error as? PipelineError)?.description.contains("the old one was kept") == true
        }
        #expect(try Data(contentsOf: Self.dictionary(root)) == old)
        let folder = Self.dictionary(root).deletingLastPathComponent().path
        #expect(
            try FileManager.default.contentsOfDirectory(atPath: folder) == ["dictionary.sqlite"])
    }

    @Test
    internal func `REQ-IMP-2 an invalid override line fails the build`() throws {
        let root = try Self.root(overrides: "{\"spelling\": \"x\"}\n")
        #expect(throws: PipelineError.self) { try BuildRunner(root: root.url).run() }
        #expect(!FileManager.default.fileExists(atPath: Self.dictionary(root).path))
        let error = PipelineError.invalidRecord(file: "data/overrides.jsonl", line: 1, reason: "r")
        #expect(error.description == "data/overrides.jsonl, line 1: r")
    }

    @Test
    internal func `REQ-OUT-2 the report counts sources, kinds, labels, and families`() throws {
        let override =
            #"{"spelling": "Worcester", "kind": "place", "context": "Worcester, Massachusetts", "#
            + #""prons": [{"ipa": "ˈwʊstɚ", "lang": "en-US", "label": "local", "tags": []}]}"#
        let root = try Self.root(overrides: override + "\n")
        _ = try BuildRunner(root: root.url).run()
        let report = try ReportCommand.text(root: root.url)
        #expect(report.contains("| cmudict | 13 | 8 | 2 |"))
        #expect(report.contains("| override | 1 | 1 | 0 |"))
        #expect(report.contains("- cmudict: invalid pronunciation: noPrimaryStress: 2"))
        #expect(report.contains("- place: 1"))
        #expect(report.contains("- local: 1"))
        #expect(report.contains("- 1: "))
        #expect(report.contains("## Coverage (REQ-OUT-3, D-116)"))
        #expect(report.contains("| Massachusetts place names | 1 | 0.0 | 100.0 | 100.0 |"))
        #expect(report.contains("| Top 10,000 US surnames | 2 | 0.0 | 50.0 | 50.0 |"))
        #expect(report.contains("missing until M18"))
    }

    @Test
    internal func `REQ-OUT-4 the source table comes from the manifest`() async throws {
        let root = try Self.root()
        _ = try BuildRunner(root: root.url).run()
        let sources = try await DictionaryReader(url: Self.dictionary(root)).sources()
        #expect(
            sources.map(\.code.rawValue) == [
                "cmudict", "census_first_names", "census_last_names", "word_frequency",
            ])
        #expect(sources.map(\.rank) == [9, 12, 13, 14])
        #expect(sources.first?.credit == "credit")
    }

    @Test
    internal func `D-117 a source of pronunciations with no manifest entry fails plainly`() throws {
        let root = try Self.root()
        let line =
            #"{"spelling": "zebra", "kind": "word", "#
            + #""prons": [{"ipa": "ˈzibɹə", "lang": "en-US", "tags": []}]}"#
        try root.write(Data((line + "\n").utf8), to: "data/overrides.jsonl")
        #expect {
            try BuildRunner(root: root.url).run()
        } throws: { error in
            (error as? PipelineError)?.description.contains("override gives pronunciations") == true
        }
    }

    @Test
    internal func `REQ-OUT-2 report prints the last build's report, or says there is none`() throws
    {
        let root = try Self.root()
        #expect(throws: PipelineError.noReport) { try ReportCommand.text(root: root.url) }
        #expect(PipelineError.noReport.description.contains("pronounce-pipeline build"))
        _ = try BuildRunner(root: root.url).run()
        #expect(try ReportCommand.text(root: root.url).hasPrefix("# Build report"))
    }

    @Test
    internal func `REQ-PIPE-3 a missing override list or raw file fails plainly`() throws {
        let root = try Self.root()
        try FileManager.default.removeItem(
            at: root.url.appendingPathComponent(PipelineConstants.overridesPath))
        #expect(throws: PipelineError.missingInput("data/overrides.jsonl")) {
            try BuildRunner(root: root.url).run()
        }
        #expect(
            PipelineError.missingInput("data/overrides.jsonl").description
                == "data/overrides.jsonl is missing.")
    }
}
