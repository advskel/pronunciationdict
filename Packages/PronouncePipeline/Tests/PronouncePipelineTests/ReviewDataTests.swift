import Foundation
import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of the accepted answers of the review, `data/review/` (REQ-REV-2, REQ-REV-3).
internal struct ReviewDataTests {
    /// The folder.
    private static let folder = EvaluationTests.repository.appendingPathComponent(
        PipelineConstants.reviewFolder)

    /// The accepted chunks of a list, with their answers.
    ///
    /// - Parameter list: The list.
    /// - Returns: The chunks; none for a list not asked yet.
    /// - Throws: An error if a file cannot be read.
    private static func chunks<Answer: Decodable>(of list: ReviewList) throws
        -> [(name: String, answers: [Answer])]
    {
        try ReviewChunkName.accepted(list, in: folder).map { name in
            (
                name.description,
                try CategoryLines.read(
                    folder.appendingPathComponent("\(name).jsonl"), path: name.description)
            )
        }
    }

    /// The number of answers in each accepted chunk of every list.
    ///
    /// - Returns: The numbers, by the chunk's name.
    /// - Throws: An error if a file cannot be read.
    private static func counts() throws -> [String: Int] {
        var counts: [String: Int] = [:]
        for name in ReviewList.allCases.flatMap({ ReviewChunkName.accepted($0, in: folder) }) {
            let text = try String(
                contentsOf: folder.appendingPathComponent("\(name).jsonl"), encoding: .utf8)
            counts[name.description] = text.split(separator: "\n").count
        }
        return counts
    }

    @Test
    internal func `REQ-REV-3 every accepted answer keeps the rules, one for a word`() throws {
        var seen: Set<ExactText> = []
        let chunks: [(name: String, answers: [SenseAnswer])] = try Self.chunks(of: .wordSenses)
        for chunk in chunks {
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
        let counts = try Self.counts()
        #expect(log.count == counts.count)
        for line in log {
            #expect(counts[line.chunk] == line.kept, "\(line.chunk)")
            #expect(
                Double(line.right) >= PipelineConstants.reviewFewestRight * Double(line.hidden),
                "\(line.chunk)")
        }
    }

    @Test(arguments: [ReviewList.contexts, .search])
    internal func `REQ-REV-9 every accepted answer about a description keeps the rules`(
        _ list: ReviewList
    ) throws {
        var seen: Set<DescriptionKey> = []
        let chunks: [(name: String, answers: [DescriptionAnswer])] = try Self.chunks(of: list)
        for chunk in chunks {
            for answer in chunk.answers {
                let place = "\(chunk.name): \(answer.spelling)"
                #expect(seen.insert(answer.key).inserted, "\(place) is given twice")
                // D-406: the AI writes nothing about a person.
                #expect(EntryKind(code: answer.kind).map { $0 != .person } == true, "\(place)")
                let isLinked = answer.link.map(DescriptionAnswer.isLink)
                #expect(isLinked == (answer.judgment == .open ? nil : true), "\(place)")
                let isCorrection = answer.correction.map { text in
                    DescriptionAnswer.isCorrection(text, of: answer.description)
                }
                #expect(isCorrection == (answer.judgment == .corrected ? true : nil), "\(place)")
            }
        }
    }

    @Test(arguments: ["INSTRUCTIONS.md", "INSTRUCTIONS-contexts.md", "INSTRUCTIONS-search.md"])
    internal func `REQ-REV-2 no example of the instructions is a word of the evaluation set`(
        _ file: String
    ) throws {
        let text = try String(
            contentsOf: Self.folder.appendingPathComponent(file), encoding: .utf8)
        var examples: Set<String> = []
        for match in text.matches(of: try Regex(#"\*([^*\n]+)\*"#)) {
            examples.insert(String(match.output[1].substring ?? ""))
        }
        // The lines given: "number | word | sounds", or with a kind and a description.
        for line in text.split(separator: "\n") {
            let cells = line.components(separatedBy: PipelineConstants.lineSeparator)
            if cells.count >= 3, Int(cells[0]) != nil {
                examples.insert(cells[1])
            }
        }
        #expect(examples.count > 3)
        let words = try EvaluationSet.read(root: EvaluationTests.repository)
            .map(\.record.spelling)
        #expect(examples.isDisjoint(with: words), "\(examples.intersection(words))")
    }
}
