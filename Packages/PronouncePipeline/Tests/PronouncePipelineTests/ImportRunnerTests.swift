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
            "census_last_names": ("l.xlsx", Fixture.data("last-names.xlsx")),
            "word_frequency": ("large_en.msgpack.gz", Fixture.data("large_en.msgpack.gz")),
            "test_cities": ("us_cities.csv", Data("CITY,STATE_CODE\nPeabody,MA\nSalem,OR\n".utf8)),
            "sayhow": ("s.tar.gz", Data("{}".utf8)),
            "generated": ("g.jsonl", Data("{}".utf8)),
            "unhandled": ("u.txt", Data("u".utf8)),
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
        #expect(throws: PipelineError.noImporter("unhandled")) { try runner.run("unhandled") }
        // D-170: Say How?'s file is an archive, which "{}" is not.
        #expect(
            throws: PipelineError.unreadableFile(
                file: "data/raw/sayhow/s.tar.gz", reason: "not a gzip file")
        ) { try runner.run("sayhow") }
        #expect(throws: PipelineError.self) { try runner.run("moby") }
    }

    @Test
    internal func `D-321 importing the AI answers reads the accepted chunks`() throws {
        let root = try Self.root()
        let chunk =
            #"{"spelling": "Raynham", "kind": "place", "context": "Raynham, Massachusetts", "#
            + #""prons": [{"ipa": "ˈɹeɪnəm", "reviewed": false}]}"# + "\n"
        try root.write(Data(chunk.utf8), to: "data/generated/places-1.jsonl")
        try root.write(Data("{}\n".utf8), to: "data/generated/log.jsonl")
        let lines = try ImportRunner(root: root.url).run("generated")
        #expect(lines.first?.hasPrefix("generated: 1 rows read, 1 records written") == true)
        #expect(root.text("data/work/generated.jsonl")?.contains("Raynham") == true)
    }

    @Test
    internal func `REQ-PIPE-3 an output that cannot be written fails plainly`() throws {
        let root = try Self.root()
        try root.write(Data(), to: "data/work")
        #expect(throws: PipelineError.self) { try ImportRunner(root: root.url).run("cmudict") }
    }

    @Test
    internal func `REQ-SRC-1 import refuses a raw file whose hash is not the manifest's (R1-34)`()
        throws
    {
        let root = try Self.root()
        try root.write(Data("lead L EH1 D\n".utf8), to: "data/raw/cmudict/cmudict.dict")
        try root.write(Data("x".utf8), to: "data/raw/census_first_names/f.xlsx")
        let runner = ImportRunner(root: root.url)
        for code in ["cmudict", "census_first_names"] {
            let error = #expect(throws: PipelineError.self) { try runner.run(code) }
            guard case .unreadableFile(let file, let reason) = error else {
                Issue.record("\(code): \(String(describing: error))")
                continue
            }
            #expect(file.hasPrefix("data/raw/\(code)/"))
            #expect(reason.contains("manifest's"))
            #expect(reason.contains("pronounce-pipeline fetch \(code)"))
        }
        #expect(root.text("data/work/cmudict.jsonl") == nil)
    }

    @Test
    internal func `REQ-SRC-1 build's lists are checked against the manifest too (R1-34)`() throws {
        let root = try Self.root()
        let manifest = try Manifest.read(root: root.url)
        #expect(throws: Never.self) {
            try RawFile.read("word_frequency", root: root.url, manifest: manifest)
        }
        try root.write(Data("changed".utf8), to: "data/raw/word_frequency/large_en.msgpack.gz")
        #expect(throws: PipelineError.self) {
            try RawFile.read("word_frequency", root: root.url, manifest: manifest)
        }
    }

    @Test
    internal func `REQ-IMP-3 an importer reads only its own folder under data raw`() throws {
        let root = try Self.root()
        // The silver file is in gold's folder and the work folder, but not in its own.
        try root.write(Fixture.data("us_silver.json"), to: "data/raw/misaki_gold/us_silver.json")
        try root.write(Fixture.data("us_silver.json"), to: "data/work/us_silver.json")
        #expect(throws: PipelineError.missingInput("data/raw/misaki_silver/us_silver.json")) {
            try ImportRunner(root: root.url).run("misaki_silver")
        }
        let manifest = try Manifest.read(root: root.url)
        let file = try RawFile.read("amepd", root: root.url, manifest: manifest)
        #expect(file.path == "data/raw/amepd/cmudict")
    }

    @Test
    internal func `REQ-PIPE-3 import of a list says what it is for and writes nothing (R1-38)`()
        throws
    {
        let root = try Self.root()
        let runner = ImportRunner(root: root.url)
        let words = try runner.run("word_frequency")
        #expect(words.count == 1)
        #expect(words[0].hasPrefix("word_frequency: 12 words read."))
        #expect(words[0].contains("popularity") && words[0].contains("nothing is imported"))
        let cities = try runner.run("test_cities")
        #expect(cities.count == 1)
        #expect(cities[0].hasPrefix("test_cities: 2 rows read."))
        #expect(cities[0].contains("coverage table") && cities[0].contains("nothing is imported"))
        #expect(!cities[0].contains("no importer"))
        let work = root.url.appendingPathComponent("data/work").path
        #expect(!FileManager.default.fileExists(atPath: work))
    }

    @Test
    internal func `REQ-IMP-2 import counts the null values Misaki's rules skip (R1-37)`() throws {
        let root = try Self.root()
        let lines = try ImportRunner(root: root.url).run("misaki_gold")
        #expect(lines.contains("misaki_gold: 2 null values skipped"))
        let cmudict = try ImportRunner(root: root.url).run("cmudict")
        #expect(!cmudict.contains { $0.contains("null") })
    }

    @Test
    internal func `D-96 the last-names list is read from a workbook cut from its file`() throws {
        let root = try Self.root()
        let lines = try ImportRunner(root: root.url).run("census_last_names")
        let expected = "census_last_names: 7 names read, 0 rows rejected "
        #expect(lines == [expected + "(data/work/census_last_names.rejects.tsv)"])
    }

    @Test
    internal func `REQ-IMP-2 an AI's answer for a title or several names is rejected (D-521)`()
        throws
    {
        let root = try TemporaryRoot()
        // A brand may have the sign.
        let answers: [(String, EntryKind)] = [
            ("Alieva", .name), ("Aliyeva/Alieva", .name), ("J:son", .name), ("AC/DC", .brand),
        ]
        let lines = try answers.map { spelling, kind in
            RecordWriter.line(
                for: try Record(
                    spelling: spelling,
                    kind: kind,
                    pronunciations: [RecordPronunciation(ipa: "ɑ")]
                ))
        }
        try root.write(
            Data(lines.joined(separator: "\n").utf8), to: "data/generated/world-names-1.jsonl")
        let result = try GeneratedImporter.importChunks(root: root.url)
        #expect(result.records.map(\.spelling) == ["Alieva", "J:son", "AC/DC"])
        #expect(result.rowsRead == 4)
        #expect(result.rejects.map(\.reason.description) == [RejectReason.noName.description])
        #expect(result.rejects.map(\.text) == ["Aliyeva/Alieva"])
    }
}
