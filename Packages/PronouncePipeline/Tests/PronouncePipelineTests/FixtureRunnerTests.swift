import ArgumentParser
import Foundation
import PronounceKit
import PronounceStore
import Testing

@testable import PronouncePipeline

/// Tests of `fixture` and of the committed dictionaries, which the gate checks (D-119, D-123,
/// REQ-DB-7, REQ-DEV-8).
internal struct FixtureRunnerTests {
    /// The repository's folder, found from this file's place in it.
    private static let repository = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .deletingLastPathComponent()

    /// The fixture's folder.
    private static let fixtures = repository.appendingPathComponent(
        PipelineConstants.fixturesFolder)

    /// The committed fixture dictionary.
    private static let committedFixture = fixtures.appendingPathComponent(
        PipelineConstants.fixtureDictionary)

    @Test
    internal func `REQ-DEV-8 the fixture dictionary matches its records`() throws {
        let root = try TemporaryRoot()
        let output = root.url.appendingPathComponent("fixture.sqlite")
        _ = try FixtureRunner(folder: Self.fixtures).build(to: output)
        let difference = try DictionaryCheck.firstDifference(
            between: Self.committedFixture, and: output)
        #expect(
            difference == nil,
            "data/fixtures/dictionary.sqlite is out of date; run `pronounce-pipeline fixture`")
    }

    @Test
    internal func `REQ-DEV-8 the committed dictionary is a database of the supported version`()
        throws
    {
        let url = Self.repository.appendingPathComponent(PipelineConstants.dictionaryPath)
        let head = (try? FileHandle(forReadingFrom: url).readData(ofLength: 64)) ?? Data()
        #expect(
            !(String(bytes: head, encoding: .utf8) ?? "").hasPrefix("version https://git-lfs"),
            "App/Resources/dictionary.sqlite is a Git LFS pointer; run `git lfs pull`")
        let reader = try DictionaryReader(url: url)
        #expect(reader.facts.schemaVersion == 5)
        #expect(reader.facts.entryCount > 0)
    }

    @Test
    internal func `REQ-DB-9 the fixture dictionary answers each of the four reads`() async throws {
        let reader = try DictionaryReader(url: Self.committedFixture)
        let lead = try await reader.entries(forKey: "lead")
        #expect(lead.first?.pronunciations.map(\.note) == ["noun, verb", "noun: metal"])
        let peabody = try await reader.entries(forKey: "peabodyma")
        #expect(peabody.first?.pronunciations.first?.label == .common)
        let keys = try await reader.searchKeys()
        #expect(keys.first { $0.key == "the" }?.popularity == 255)
        let matches = try await reader.fullTextMatches(for: "lod")
        #expect(matches.map(\.spelling) == ["Łódź"])
        let sources = try await reader.sources()
        #expect(sources.first?.code == .override)
        #expect(sources.last?.rank == PipelineConstants.firstListRank + 2)
    }

    @Test
    internal func `D-119 the fixture has 40 to 80 entries, of every kind but topic (R1-7)`()
        async throws
    {
        let reader = try DictionaryReader(url: Self.committedFixture)
        #expect((40...80).contains(reader.facts.entryCount))
        var kinds: Set<EntryKind> = []
        var labels: Set<PronunciationLabel> = []
        for row in try await reader.searchKeys() {
            for entry in try await reader.entries(forKey: row.key) {
                kinds.insert(entry.kind)
                labels.formUnion(entry.pronunciations.map(\.label))
            }
        }
        // REQ-CAT-1: after the category step, no entry is a topic.
        #expect(kinds == Set(EntryKind.allCases).subtracting([.topic]))
        #expect(labels.isSuperset(of: [.common, .also, .local, .own, .american, .original]))
        #expect(labels.contains(.aiAnswer))
        let first = { (key: String) in try await reader.entries(forKey: key).first }
        // D-131: a capitalized key of Misaki gold that the name lists lack is a word, and so is
        // one that starts with a capital, an apostrophe, and a small letter; Polish is listed.
        let moscow = try #require(try await first("moscow"))
        #expect(moscow.kind == .word)
        #expect(moscow.spelling == "Moscow")
        #expect(
            moscow.pronunciations.first?.sources.map(\.rawValue)
                == ["misaki_gold", "misaki_silver"])
        #expect(try await first("im")?.kind == .word)
        #expect(try await first("im")?.spelling == "I'm")
        let polish = try await reader.entries(forKey: "polish")
        #expect(polish.map(\.kind) == [.word, .name])
        #expect(polish.last?.detail == "surname")
        // D-133, D-135: a key whose sources wrote hw, and one whose source wrote ɝɹ.
        #expect(try await first("elsewhere")?.pronunciations.map(\.ipa) == ["ˈɛlˌswɛɹ"])
        #expect(try await first("sirs")?.pronunciations.map(\.ipa) == ["sɝz"])
    }

    @Test
    internal func `D-119 the fixture command builds the fixture from its folder (R1-52)`() throws {
        let root = try TemporaryRoot()
        let folder = root.url.appendingPathComponent(PipelineConstants.fixturesFolder)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let inputs = try FileManager.default.contentsOfDirectory(atPath: Self.fixtures.path)
            .filter { $0 != PipelineConstants.fixtureDictionary && !$0.hasPrefix(".") }
        for name in inputs {
            try FileManager.default.copyItem(
                at: Self.fixtures.appendingPathComponent(name),
                to: folder.appendingPathComponent(name))
        }
        var command = try PipelineTool.parseAsRoot(["fixture", "--root", root.url.path])
        #expect(command is FixtureCommand)
        try command.run()
        let built = folder.appendingPathComponent(PipelineConstants.fixtureDictionary)
        #expect(
            try DictionaryCheck.firstDifference(between: Self.committedFixture, and: built) == nil)
    }

    @Test
    internal func `D-123 the fixture is built from its own folder and fails plainly without it`()
        throws
    {
        let root = try TemporaryRoot()
        let runner = FixtureRunner(folder: root.url)
        // R1-54: the missing manifest is named from the repository's root, as the files are.
        #expect(throws: PipelineError.missingInput("data/fixtures/sources.json")) {
            try runner.build(to: root.url.appendingPathComponent("d.sqlite"))
        }
        let manifest =
            #"{"date": "2026-12-13", "sources": [{"code": "cmudict", "name": "CMUdict", "#
            + #""url": "u", "version": "v", "license": "l", "credit": "c", "files": []}]}"#
        try root.write(Data(manifest.utf8), to: "sources.json")
        #expect(throws: PipelineError.missingInput("data/fixtures/cmudict.jsonl")) {
            try runner.build(to: root.url.appendingPathComponent("d.sqlite"))
        }
        try root.write(Data("{}\n".utf8), to: "cmudict.jsonl")
        #expect {
            try runner.build(to: root.url.appendingPathComponent("d.sqlite"))
        } throws: { error in
            guard case PipelineError.invalidRecord(let file, let line, _) = error else {
                return false
            }
            return file == "cmudict.jsonl" && line == 1
        }
        // D-188: the fixture has a drop list of its own, read as the repository's is.
        let record =
            #"{"spelling": "zebra", "kind": "word", "#
            + #""prons": [{"ipa": "ˈzibɹə", "lang": "en-US", "tags": []}]}"#
        try root.write(Data((record + "\n").utf8), to: "cmudict.jsonl")
        for list in ["census_last_names", "census_first_names", "word_frequency"] {
            try root.write(Data("zebra\t1\n".utf8), to: "\(list).tsv")
        }
        try root.write(Data(BuildFixture.chineseList.utf8), to: "pinyin.tsv")
        #expect(throws: PipelineError.missingInput("data/fixtures/drops.tsv")) {
            try runner.build(to: root.url.appendingPathComponent("d.sqlite"))
        }
        let stale = [
            "zebra", "word", "", "en-US", "ˈzɛbɹə", "cmudict", "r", "https://e.org/a", "2026-12-16",
        ]
        try root.write(Data(BuildFixture.dropList([stale]).utf8), to: "drops.tsv")
        #expect {
            try runner.build(to: root.url.appendingPathComponent("d.sqlite"))
        } throws: { error in
            guard case PipelineError.invalidRecord("data/fixtures/drops.tsv", 2, _) = error else {
                return false
            }
            return true
        }
        try root.write(Data(BuildFixture.dropList([]).utf8), to: "drops.tsv")
        #expect(try runner.build(to: root.url.appendingPathComponent("d.sqlite")) == 1)
    }
}
