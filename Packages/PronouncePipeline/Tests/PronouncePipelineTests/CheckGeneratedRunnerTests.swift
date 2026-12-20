import Foundation
import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of `check-generated` and the chunk files on disk (REQ-GEN-3 to REQ-GEN-6, D-314,
/// D-322, D-323).
internal struct CheckGeneratedRunnerTests {
    /// The chunk the tests use.
    private static let name = ChunkName(list: .places, number: 2)

    /// A repository with instructions and one waiting chunk of 20 places and five canaries.
    ///
    /// - Returns: The root and the chunk.
    /// - Throws: An error if a file cannot be written.
    private static func repository() throws -> (TemporaryRoot, PendingChunk) {
        let root = try TemporaryRoot()
        try root.write(
            Data("# Instructions\n\nVersion 3, December 19, 2026.\n".utf8),
            to: "data/generated/INSTRUCTIONS.md")
        let chunk = PendingChunk(name: name, root: root.url)
        let lines = (0..<20).map(ChunkCheckTests.place) + ChunkCheckTests.canaries.map(\.line)
        try chunk.write(lines: lines, canaries: ChunkCheckTests.canaries)
        return (root, chunk)
    }

    /// The answer lines for some lines, the canaries close.
    ///
    /// - Parameter lines: The lines.
    /// - Returns: The answers.
    private static func answers(_ lines: [GapLine]) -> [String] {
        lines.map { line in
            line.spelling.hasPrefix("Peabod")
                ? ChunkCheckTests.answer(line, ipa: "ˈpibədi") : ChunkCheckTests.answer(line)
        }
    }

    /// Writes an answer part.
    ///
    /// - Parameters:
    ///   - lines: The answers.
    ///   - number: The part's number.
    ///   - chunk: The chunk.
    /// - Throws: An error if it cannot be written.
    private static func writePart(_ lines: [String], _ number: Int, of chunk: PendingChunk) throws {
        try Data(lines.map { $0 + "\n" }.joined().utf8).write(to: chunk.partFile(number))
    }

    @Test
    internal func `D-314 parts are joined, and a cut-off chunk resumes with its unanswered lines`()
        throws
    {
        let (root, chunk) = try Self.repository()
        let lines = try chunk.lines()
        #expect(PendingChunk.names(root: root.url) == [Self.name])
        #expect(try chunk.lines() == lines)
        #expect(try chunk.canaries() == ChunkCheckTests.canaries)
        #expect(chunk.nextPartNumber == 1)
        let answers = Self.answers(lines)
        try Self.writePart(Array(answers[0..<10]), 1, of: chunk)
        try Self.writePart(Array(answers[10..<15]), 2, of: chunk)
        // A cut-off: the next subagent gets the lines no part answers, from part 3.
        #expect(chunk.nextPartNumber == 3)
        #expect(try chunk.unanswered() == Array(lines[15...]))
        try Self.writePart(Array(answers[15...]), 3, of: chunk)
        #expect(try chunk.unanswered().isEmpty)
        #expect(try chunk.answers() == answers)
    }

    @Test
    internal func `REQ-GEN-5 an accepted chunk is saved, logged, and its work files deleted`()
        throws
    {
        let (root, chunk) = try Self.repository()
        let lines = try chunk.lines()
        var answers = Self.answers(lines)
        answers.remove(at: 0)
        try Self.writePart(answers, 1, of: chunk)
        let printed = try CheckGeneratedRunner(root: root.url).run(Self.name, date: "2026-12-19")
        #expect(printed.first?.hasPrefix("places-2 accepted: 1 of 25 lines failed") == true)
        #expect(printed.last == "dropped, back to gaps: \(lines[0].text)")
        let saved = try #require(root.text("data/generated/places-2.jsonl"))
        let records = try RecordFileReader.records(
            from: saved, file: "places-2.jsonl", isFromOverrideList: false)
        #expect(records.count == 19)
        #expect(records.allSatisfy { $0.pronunciations.allSatisfy { !$0.reviewed } })
        let log = try #require(root.text("data/generated/log.jsonl"))
        let line = try JSONDecoder().decode(GeneratedLogLine.self, from: Data(log.utf8))
        #expect(
            line
                == GeneratedLogLine(
                    chunk: "places-2",
                    model: "Claude Opus 5.5",
                    effort: "medium",
                    instructions: 3,
                    date: "2026-12-19",
                    asked: 25,
                    kept: 19,
                    dropped: 1,
                    canaries: 5,
                    closeCanaries: 5
                ))
        #expect(PendingChunk.names(root: root.url).isEmpty)
        #expect(chunk.parts.isEmpty)
        #expect(throws: PipelineError.badChunk("places-2 is already accepted.")) {
            try CheckGeneratedRunner(root: root.url).run(Self.name, date: "2026-12-19")
        }
        // D-323: the importer reads the chunk, not the log or the instructions.
        let imported = try GeneratedImporter.importChunks(root: root.url)
        #expect(imported.records == records)
        #expect(try AcceptedChunks.read(root: root.url).highestNumber(in: .places) == 2)
    }

    @Test
    internal func `REQ-GEN-4 a rejected chunk's parts are deleted and it waits to be generated`()
        throws
    {
        let (root, chunk) = try Self.repository()
        let lines = try chunk.lines()
        // Three of 25 lines missing is more than 10%.
        try Self.writePart(Array(Self.answers(lines).dropFirst(3)), 1, of: chunk)
        #expect(throws: PipelineError.self) {
            try CheckGeneratedRunner(root: root.url).run(Self.name, date: "2026-12-19")
        }
        #expect(chunk.parts.isEmpty)
        #expect(PendingChunk.names(root: root.url) == [Self.name])
        #expect(root.text("data/generated/places-2.jsonl") == nil)
        #expect(throws: PipelineError.badChunk("places-2 has no answer parts yet.")) {
            try CheckGeneratedRunner(root: root.url).run(Self.name, date: "2026-12-19")
        }
    }

    @Test
    internal func `REQ-GEN-2 a chunk without P-GEN-3 canaries is refused, its files kept`()
        throws
    {
        let (root, chunk) = try Self.repository()
        let lines = try chunk.lines()
        try Self.writePart(Self.answers(lines), 1, of: chunk)
        // R4-41: an emptied canaries file once let any valid answers pass.
        try Data().write(to: chunk.canariesFile)
        #expect(
            throws: PipelineError.badChunk(
                "places-2 has 0 canaries, not P-GEN-3's 5; write it again with gaps.")
        ) {
            try CheckGeneratedRunner(root: root.url).run(Self.name, date: "2026-12-19")
        }
        #expect(chunk.parts.count == 1)
        #expect(root.text("data/generated/places-2.jsonl") == nil)
        #expect(root.text("data/generated/log.jsonl") == nil)
    }

    @Test
    internal func `D-323 chunk names are a list, a hyphen, and a number from 1`() {
        #expect(ChunkName("given-names-12") == ChunkName(list: .givenNames, number: 12))
        #expect(ChunkName("places-1")?.description == "places-1")
        for text in ["places", "places-0", "places-01", "log", "towns-1", "places-1.jsonl"] {
            #expect(ChunkName(text) == nil, "\(text)")
        }
        #expect(GapLine(text: "St. Paul | St. Paul, Minnesota").context == "St. Paul, Minnesota")
        #expect(GapLine(text: "Kaur") == GapLine(spelling: "Kaur"))
    }
}
