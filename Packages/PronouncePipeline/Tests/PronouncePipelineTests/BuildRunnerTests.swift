import Foundation
import PronounceKit
import PronounceStore
import Testing

@testable import PronouncePipeline

/// Tests of `build` and `report` (`05` §1, REQ-OUT-1 to -4, REQ-MRG-10, REQ-PIPE-2, REQ-PIPE-3).
internal struct BuildRunnerTests {
    @Test
    internal func `REQ-PIPE-2 two builds give the same bytes`() throws {
        let root = try BuildFixture.root()
        let lines = try BuildRunner(root: root.url).run()
        #expect(lines.first?.hasPrefix("App/Resources/dictionary.sqlite: ") == true)
        let first = try Data(contentsOf: BuildFixture.dictionary(root))
        _ = try BuildRunner(root: root.url).run()
        #expect(try Data(contentsOf: BuildFixture.dictionary(root)) == first)
        #expect(try DictionaryCheck.problems(in: BuildFixture.dictionary(root)).isEmpty)
    }

    @Test
    internal func `REQ-OUT-1 a failed check leaves the old file and fails`() throws {
        let root = try BuildFixture.root()
        _ = try BuildRunner(root: root.url).run()
        let old = try Data(contentsOf: BuildFixture.dictionary(root))
        var runner = BuildRunner(root: root.url)
        runner.builder.check = { _ in ["zebra has no key"] }
        #expect {
            try runner.run()
        } throws: { error in
            guard case PipelineError.checkFailed(let problems) = error else {
                return false
            }
            return problems == ["zebra has no key"]
                && (error as? PipelineError)?.description.contains("the old one was kept") == true
        }
        #expect(try Data(contentsOf: BuildFixture.dictionary(root)) == old)
        let folder = BuildFixture.dictionary(root).deletingLastPathComponent().path
        #expect(
            try FileManager.default.contentsOfDirectory(atPath: folder) == ["dictionary.sqlite"])
    }

    @Test
    internal func `REQ-PIPE-3 a report that cannot be written leaves the old dictionary (R1-48)`()
        throws
    {
        let entry = { (spelling: String) in
            #"{"spelling": "\#(spelling)", "kind": "word", "#
                + #""prons": [{"ipa": "ˈzibɹə", "lang": "en-US", "tags": []}]}"# + "\n"
        }
        let root = try BuildFixture.root(overrides: entry("zebra"))
        _ = try BuildRunner(root: root.url).run()
        let old = try Data(contentsOf: BuildFixture.dictionary(root))
        // Another override entry, so that a second build differs, and a file where the report's
        // folder should be, so that the report cannot be written.
        try root.write(Data((entry("zebra") + entry("zebras")).utf8), to: "data/overrides.jsonl")
        let folder = root.url.appendingPathComponent("data/out")
        try FileManager.default.removeItem(at: folder)
        try root.write(Data("x".utf8), to: "data/out")
        #expect {
            try BuildRunner(root: root.url).run()
        } throws: { error in
            guard case PipelineError.writeFailed(let path, _) = error else {
                return false
            }
            return path.hasSuffix(PipelineConstants.reportPath)
        }
        #expect(try Data(contentsOf: BuildFixture.dictionary(root)) == old)
        let resources = BuildFixture.dictionary(root).deletingLastPathComponent().path
        #expect(
            try FileManager.default.contentsOfDirectory(atPath: resources)
                == ["dictionary.sqlite"])
        // With the folder back, the same build goes through and the dictionary changes.
        try FileManager.default.removeItem(at: folder)
        _ = try BuildRunner(root: root.url).run()
        #expect(try Data(contentsOf: BuildFixture.dictionary(root)) != old)
    }

    @Test
    internal func `REQ-IMP-2 the build's report counts each name list's rejected rows (R1-51)`()
        throws
    {
        let root = try BuildFixture.root()
        _ = try BuildRunner(root: root.url).run()
        let report = try ReportCommand.text(root: root.url)
        // Both lists are the fixture with five names and one row that cannot be read.
        #expect(report.contains("| census_last_names | 6 | 5 | 1 |"))
        #expect(report.contains("| census_first_names | 6 | 5 | 1 |"))
        #expect(report.contains("- census_last_names: malformed row: 1"))
        // R1-37: CMUdict has no null value to skip.
        #expect(report.contains("(`05` §3): none.\n"))
    }

    @Test
    internal func `REQ-OUT-2 the build's report names the null values Misaki skips (R1-37)`()
        throws
    {
        let gold = (name: "us_gold.json", data: Fixture.data("us_gold.json"))
        let root = try BuildFixture.root(overrides: "", adding: ["misaki_gold": gold])
        _ = try BuildRunner(root: root.url).run()
        let report = try ReportCommand.text(root: root.url)
        #expect(report.contains("(`05` §3): misaki_gold 2.\n"))
    }

    @Test
    internal func `REQ-IMP-2 an invalid override line fails the build`() throws {
        let root = try BuildFixture.root(overrides: "{\"spelling\": \"x\"}\n")
        #expect(throws: PipelineError.self) { try BuildRunner(root: root.url).run() }
        #expect(!FileManager.default.fileExists(atPath: BuildFixture.dictionary(root).path))
        let error = PipelineError.invalidRecord(file: "data/overrides.jsonl", line: 1, reason: "r")
        #expect(error.description == "data/overrides.jsonl, line 1: r")
    }

    @Test
    internal func `REQ-OUT-2 the report counts sources, kinds, labels, and families`() throws {
        let override =
            #"{"spelling": "Worcester", "kind": "place", "context": "Worcester, Massachusetts", "#
            + #""prons": [{"ipa": "ˈwʊstɚ", "lang": "en-US", "label": "local", "tags": []}]}"#
        let root = try BuildFixture.root(overrides: override + "\n")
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
        #expect(report.contains("| Slang of the evaluation set | — | no evaluation set"))
    }

    @Test
    internal func `REQ-OUT-4 the source table comes from the manifest`() async throws {
        let root = try BuildFixture.root()
        _ = try BuildRunner(root: root.url).run()
        let sources = try await DictionaryReader(url: BuildFixture.dictionary(root)).sources()
        #expect(
            sources.map(\.code.rawValue) == [
                "cmudict", "census_first_names", "census_last_names", "word_frequency",
            ])
        #expect(sources.map(\.rank) == [9, 14, 15, 16])
        #expect(sources.first?.credit == "credit")
    }

    @Test
    internal func `D-117 a source of pronunciations with no manifest entry fails plainly`() throws {
        let root = try BuildFixture.root()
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
        let root = try BuildFixture.root()
        #expect(throws: PipelineError.noReport) { try ReportCommand.text(root: root.url) }
        #expect(PipelineError.noReport.description.contains("pronounce-pipeline build"))
        _ = try BuildRunner(root: root.url).run()
        #expect(try ReportCommand.text(root: root.url).hasPrefix("# Build report"))
    }

    @Test
    internal func `REQ-PIPE-3 a missing override list or raw file fails plainly`() throws {
        let root = try BuildFixture.root()
        try FileManager.default.removeItem(
            at: root.url.appendingPathComponent(PipelineConstants.overridesPath))
        #expect(throws: PipelineError.missingInput("data/overrides.jsonl")) {
            try BuildRunner(root: root.url).run()
        }
        #expect(
            PipelineError.missingInput("data/overrides.jsonl").description
                == "data/overrides.jsonl is missing.")
    }

    @Test
    internal func `REQ-MRG-10 the build removes what the drop list names and reports it`()
        async throws
    {
        let root = try BuildFixture.root()
        let row = { (ipa: String) in
            [
                "lead", "word", "", "en-US", ipa, "cmudict", "the metal",
                "https://example.org/a#L2", "2026-12-16",
            ]
        }
        try root.write(
            Data(BuildFixture.dropList([row("lɛd")]).utf8), to: PipelineConstants.dropListPath)
        _ = try BuildRunner(root: root.url).run()
        let reader = try DictionaryReader(url: BuildFixture.dictionary(root))
        #expect(
            try await reader.entries(forKey: "lead").map { $0.pronunciations.map(\.ipa) } == [
                ["lid"]
            ])
        let report = try ReportCommand.text(root: root.url)
        #expect(report.contains("1 rows of `data/drops.tsv`.\n"))
        #expect(
            report.contains(
                "| lead | word |  | en-US | lɛd | cmudict | kept | the metal | "
                    + "https://example.org/a#L2 |\n"))
        // D-188: a row that matches nothing fails the build, and the old dictionary stays.
        let old = try Data(contentsOf: BuildFixture.dictionary(root))
        try root.write(
            Data(BuildFixture.dropList([row("lɪd")]).utf8), to: PipelineConstants.dropListPath)
        #expect {
            try BuildRunner(root: root.url).run()
        } throws: { error in
            guard case PipelineError.invalidRecord("data/drops.tsv", 2, let reason) = error else {
                return false
            }
            return reason.contains("cmudict does not give the word lead")
        }
        #expect(try Data(contentsOf: BuildFixture.dictionary(root)) == old)
    }

    @Test
    internal func `REQ-PIPE-3 a missing or malformed drop list fails the build plainly`() throws {
        let root = try BuildFixture.root()
        try root.write(Data("spelling\tkind\n".utf8), to: PipelineConstants.dropListPath)
        #expect {
            try BuildRunner(root: root.url).run()
        } throws: { error in
            guard case PipelineError.invalidRecord("data/drops.tsv", 1, _) = error else {
                return false
            }
            return true
        }
        try FileManager.default.removeItem(
            at: root.url.appendingPathComponent(PipelineConstants.dropListPath))
        #expect(throws: PipelineError.missingInput("data/drops.tsv")) {
            try BuildRunner(root: root.url).run()
        }
        #expect(!FileManager.default.fileExists(atPath: BuildFixture.dictionary(root).path))
    }
}
