import Foundation
import PronounceKit
import Testing

@testable import PronouncePipeline

/// The tests of `data/generated/` that a chunk's commit needs, in place of the full gate
/// (REQ-GEN-5, D-322, D-323).
internal struct GeneratedDataTests {
    /// The repository's folder.
    private static let root = EvaluationTests.repository

    /// The folder's files that are not chunks.
    private static let otherFiles: Set<String> = [
        PipelineConstants.generatedLog, PipelineConstants.generatorInstructions,
        "world-canaries.tsv",
    ]

    /// The log's lines.
    ///
    /// - Returns: The lines, decoded.
    /// - Throws: An error if a line is not a log line.
    private static func logLines() throws -> [GeneratedLogLine] {
        let url = root.appendingPathComponent(
            "\(PipelineConstants.generatedFolder)/\(PipelineConstants.generatedLog)")
        guard let data = FileManager.default.contents(atPath: url.path) else {
            return []
        }
        let text = String(bytes: data, encoding: .utf8) ?? ""
        return try text.split(separator: "\n").map { line in
            try JSONDecoder().decode(GeneratedLogLine.self, from: Data(line.utf8))
        }
    }

    @Test
    internal func `D-323 data generated holds only chunks, the log, and the instructions`() throws {
        let folder = Self.root.appendingPathComponent(PipelineConstants.generatedFolder)
        for file in try FileManager.default.contentsOfDirectory(atPath: folder.path)
        where !Self.otherFiles.contains(file) {
            let stem = file.replacingOccurrences(
                of: "." + PipelineConstants.recordsExtension, with: "")
            #expect(file.hasSuffix(".jsonl") && ChunkName(stem) != nil, "\(file)")
        }
    }

    @Test
    internal func `REQ-GEN-5 every accepted chunk is valid, not reviewed, and logged once`()
        throws
    {
        let accepted = try AcceptedChunks.read(root: Self.root)
        let log = try Self.logLines()
        #expect(log.map(\.chunk).sorted() == accepted.chunks.map(\.name.description).sorted())
        #expect(Set(log.map(\.chunk)).count == log.count)
        var matches: Set<GapMatch> = []
        var names: Set<String> = []
        for (name, records) in accepted.chunks {
            let line = try #require(log.first { $0.chunk == name.description })
            #expect(line.kept == records.count, "\(name)")
            // D-436: a chunk keeps the model that answered it.
            let models = PipelineConstants.earlierGeneratorModels.union([
                PipelineConstants.generatorModel
            ])
            #expect(models.contains(line.model), "\(name)")
            for record in records {
                // D-323: kept answers are not reviewed.
                #expect(record.pronunciations.allSatisfy { !$0.reviewed }, "\(record.spelling)")
                // D-318: a place answers a place line, of the places or the features, and a word
                // or a name a line with no context, a feature's included (D-389); a fictional
                // name's line with its series is answered by `fiction` (D-403).
                let kinds = name.list.answerKinds(hasContext: !record.context.isEmpty)
                #expect(
                    kinds.contains(record.kind)
                        && (record.kind != .place || name.list.kind == .place),
                    "\(record.spelling)")
                let match = GapMatch(
                    key: SpellingKeys.searchKey(record.spelling), context: record.context)
                // D-470: a name that another list answered as something else is asked too.
                let isNew =
                    name.list == .worldNames
                    ? !names.contains(match.key) : matches.insert(match).inserted
                if record.kind == .name {
                    names.insert(match.key)
                }
                #expect(isNew, "\(record.spelling) is answered twice")
            }
        }
    }

    @Test
    internal func `P-GEN-4 every log line has its canaries, enough close, and adds up`() throws {
        let version = try GeneratorInstructions.read(root: Self.root).version
        for line in try Self.logLines() {
            #expect(line.canaries == PipelineConstants.canariesPerChunk, "\(line.chunk)")
            #expect(line.closeCanaries >= PipelineConstants.fewestCloseCanaries, "\(line.chunk)")
            #expect(line.closeCanaries <= line.canaries, "\(line.chunk)")
            // Every line asked is kept, dropped, or a canary.
            #expect(line.asked == line.kept + line.dropped + line.canaries, "\(line.chunk)")
            #expect(line.effort == PipelineConstants.generatorEffort, "\(line.chunk)")
            #expect((1...version).contains(line.instructions), "\(line.chunk)")
        }
    }

    @Test
    internal func `D-321 the AI answers' manifest entry has a fixed version and D-312's credit`()
        throws
    {
        let manifest = try Manifest.read(root: Self.root)
        let generated = try manifest.source(PipelineConstants.generated.rawValue)
        #expect(generated.version == "accepted chunks in data/generated/, listed in log.jsonl")
        #expect(
            generated.credit == "Made by an AI model for this dictionary, not checked by a person")
        #expect(generated.name == "AI answers")
        #expect(generated.license == "CC-BY-SA-4.0")
        #expect(generated.files.isEmpty)
        // D-312: neither the company nor the model is named.
        for text in [generated.name, generated.credit, generated.version] {
            #expect(!text.contains("Claude") && !text.contains("Anthropic"))
        }
        // D-362: the build orders places by the place list, so it has a row on Data Sources.
        #expect(
            SourceRows.rows(of: manifest).contains { $0.code == PipelineConstants.usPlaces })
        #expect(SourceRows.rows(of: manifest).contains { $0.code == PipelineConstants.generated })
    }
}
