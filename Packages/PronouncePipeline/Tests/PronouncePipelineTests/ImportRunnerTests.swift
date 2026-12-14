import Foundation
import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of `import <source>` (`05` §1, REQ-IMP-1 to -3, REQ-PIPE-3).
internal struct ImportRunnerTests {
    /// A repository with every M5 source's fixture under `data/raw/`, and its manifest.
    ///
    /// - Returns: The repository.
    /// - Throws: An error when a file cannot be written.
    private static func root() throws -> TemporaryRoot {
        let root = try TemporaryRoot()
        let files: [String: (name: String, data: Data)] = [
            "cmudict": ("cmudict.dict", Fixture.data("cmudict.dict")),
            "amepd": ("cmudict", Fixture.data("amepd-cmudict")),
            "misaki_gold": ("us_gold.json", Fixture.data("us_gold.json")),
            "misaki_silver": ("us_silver.json", Fixture.data("us_silver.json")),
            "census_first_names": ("f.xlsx", Fixture.data("first-names.xlsx")),
            "wikipedia": ("w.json", Data("{}".utf8)),
        ]
        try root.writeManifest(files)
        for (code, file) in files where code != "misaki_silver" {
            try root.write(file.data, to: "data/raw/\(code)/\(file.name)")
        }
        return root
    }

    @Test
    internal func `REQ-IMP-1 import writes records and a log of rejected rows`() throws {
        let root = try Self.root()
        let lines = try ImportRunner(root: root.url).run("cmudict")
        let expected =
            "cmudict: 13 rows read, 8 records written (data/work/cmudict.jsonl), "
            + "2 rows rejected or skipped (data/work/cmudict.rejects.tsv)"
        #expect(lines == [expected])
        let records = RecordFile.read(try #require(root.text("data/work/cmudict.jsonl")))
        #expect(records.count == 8)
        #expect(records.allSatisfy { (try? $0.result.get()) != nil })
        let log = try #require(root.text("data/work/cmudict.rejects.tsv"))
        #expect(log.hasPrefix(RejectedRow.logHeader + "\nline 7\t"))
    }

    @Test
    internal func `A-6 importing Misaki writes the flap check's list`() throws {
        let root = try Self.root()
        let lines = try ImportRunner(root: root.url).run("misaki_gold")
        let check = "A-6: 0 values have a flap and no t in the spelling "
        #expect(lines.last == check + "(data/work/misaki_gold.flaps.tsv)")
        #expect(root.text("data/work/misaki_gold.flaps.tsv")?.isEmpty == true)
        _ = try ImportRunner(root: root.url).run("amepd")
        #expect(root.text("data/work/amepd.jsonl") != nil)
    }

    @Test
    internal func `D-96 importing a name list reads it and writes only its log`() throws {
        let root = try Self.root()
        let lines = try ImportRunner(root: root.url).run("census_first_names")
        let expected = "census_first_names: 5 names read, 1 rows rejected "
        #expect(lines == [expected + "(data/work/census_first_names.rejects.tsv)"])
        #expect(root.text("data/work/census_first_names.jsonl") == nil)
    }

    @Test
    internal func `REQ-PIPE-3 a missing file, an unknown source, or no importer fails`() throws {
        let root = try Self.root()
        let runner = ImportRunner(root: root.url)
        #expect(throws: PipelineError.missingInput("data/raw/misaki_silver/us_silver.json")) {
            try runner.run("misaki_silver")
        }
        #expect(throws: PipelineError.noImporter("wikipedia")) { try runner.run("wikipedia") }
        #expect(throws: PipelineError.self) { try runner.run("moby") }
    }

    @Test
    internal func `REQ-PIPE-3 an output that cannot be written fails plainly`() throws {
        let root = try Self.root()
        try root.write(Data(), to: "data/work")
        #expect(throws: PipelineError.self) { try ImportRunner(root: root.url).run("cmudict") }
    }
}
