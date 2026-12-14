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
        #expect(reader.facts.schemaVersion == 1)
        #expect(reader.facts.entryCount > 0)
    }

    @Test
    internal func `REQ-DB-9 the fixture dictionary answers each of the four reads`() async throws {
        let reader = try DictionaryReader(url: Self.committedFixture)
        let lead = try await reader.entries(forKey: "lead")
        #expect(lead.first?.pronunciations.map(\.note) == ["noun, verb", "noun: metal"])
        let peabody = try await reader.entries(forKey: "peabodyma")
        #expect(peabody.first?.pronunciations.first?.label == .local)
        let keys = try await reader.searchKeys()
        #expect(keys.first { $0.key == "the" }?.popularity == 255)
        let matches = try await reader.fullTextMatches(for: "lod pol")
        #expect(matches.map(\.spelling) == ["Łódź"])
        let sources = try await reader.sources()
        #expect(sources.first?.code == .override)
        #expect(sources.last?.rank == PipelineConstants.firstListRank + 2)
    }

    @Test
    internal func `D-123 the fixture is built from its own folder and fails plainly without it`()
        throws
    {
        let root = try TemporaryRoot()
        let runner = FixtureRunner(folder: root.url)
        #expect(throws: PipelineError.self) {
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
    }
}
