import Foundation
import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of the accepted answers of the review, `data/review/` (REQ-REV-2, REQ-REV-3).
internal struct ReviewDataTests {
    /// The folder.
    private static let folder = EvaluationTests.repository.appendingPathComponent(
        PipelineConstants.reviewFolder)

    /// The accepted chunks, with their answers.
    ///
    /// - Returns: The chunks.
    /// - Throws: An error if a file cannot be read.
    private static func chunks() throws -> [(name: String, answers: [SenseAnswer])] {
        let files = try FileManager.default.contentsOfDirectory(atPath: folder.path).sorted()
        return try files.compactMap { file in
            let stem = String(file.prefix { $0 != "." })
            guard file.hasSuffix(".jsonl"), ReviewChunkName(stem) != nil else {
                return nil
            }
            return (
                stem,
                try CategoryLines.read(folder.appendingPathComponent(file), path: file)
            )
        }
    }

    @Test
    internal func `REQ-REV-3 every accepted answer keeps the rules, one for a word`() throws {
        var seen: Set<ExactText> = []
        for chunk in try Self.chunks() {
            for answer in chunk.answers {
                let place = "\(chunk.name): \(answer.spelling)"
                #expect(seen.insert(ExactText(answer.spelling)).inserted, "\(place) is given twice")
                #expect(answer.groups.count != 1, "\(place)")
                for group in answer.groups {
                    let sense = group.parts.compactMap(PronunciationTag.init(code:))
                    #expect(
                        !sense.isEmpty && sense.count == group.parts.count && Entry.isSense(sense),
                        "\(place)")
                    #expect(!group.sounds.isEmpty, "\(place)")
                    for sound in group.sounds where sound.lang == nil {
                        #expect((try? AmericanIPA(sound.ipa))?.text == sound.ipa, "\(place)")
                    }
                }
            }
        }
    }

    @Test
    internal func `REQ-REV-3 every chunk is in the log once, with as many answers`() throws {
        let log: [CategoryLogLine] = try CategoryLines.read(
            Self.folder.appendingPathComponent(PipelineConstants.generatedLog), path: "log")
        let counts = try Dictionary(
            uniqueKeysWithValues: Self.chunks().map { ($0.name, $0.answers.count) })
        #expect(log.count == counts.count)
        for line in log {
            #expect(counts[line.chunk] == line.kept, "\(line.chunk)")
            #expect(
                Double(line.right) >= PipelineConstants.reviewFewestRight * Double(line.hidden),
                "\(line.chunk)")
        }
    }

    @Test
    internal func `REQ-REV-2 no example of the instructions is a word of the evaluation set`()
        throws
    {
        let text = try String(
            contentsOf: Self.folder.appendingPathComponent("INSTRUCTIONS.md"), encoding: .utf8)
        var examples: Set<String> = []
        for match in text.matches(of: try Regex(#"\*([^*\n]+)\*"#)) {
            examples.insert(String(match.output[1].substring ?? ""))
        }
        // The lines given: "number | word | sounds".
        for line in text.split(separator: "\n") {
            let cells = line.components(separatedBy: PipelineConstants.lineSeparator)
            if cells.count == 3, Int(cells[0]) != nil {
                examples.insert(cells[1])
            }
        }
        #expect(examples.count > 10)
        let words = try EvaluationSet.read(root: EvaluationTests.repository)
            .map(\.record.spelling)
        #expect(examples.isDisjoint(with: words), "\(examples.intersection(words))")
    }
}
