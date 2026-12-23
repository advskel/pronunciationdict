import Foundation
import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of the accepted answers of the review, `data/review/` (REQ-REV-2, REQ-REV-3).
internal struct ReviewDataTests {
    /// The folder.
    private static let folder = EvaluationTests.repository.appendingPathComponent(
        PipelineConstants.reviewFolder)

    /// The accepted chunks of the list `senses`, with their answers.
    ///
    /// - Returns: The chunks.
    /// - Throws: An error if a file cannot be read.
    private static func chunks() throws -> [(name: String, answers: [SenseAnswer])] {
        let files = try FileManager.default.contentsOfDirectory(atPath: folder.path).sorted()
        return try files.compactMap { file in
            let stem = String(file.prefix { $0 != "." })
            guard file.hasSuffix(".jsonl"), ReviewChunkName(stem)?.list == .wordSenses else {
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
        let files = try FileManager.default.contentsOfDirectory(atPath: Self.folder.path)
        let chunks = files.filter { file in
            file.hasSuffix(".jsonl") && ReviewChunkName(String(file.prefix { $0 != "." })) != nil
        }
        let counts = try Dictionary(
            uniqueKeysWithValues: chunks.map { file in
                let text = try String(
                    contentsOf: Self.folder.appendingPathComponent(file), encoding: .utf8)
                return (String(file.prefix { $0 != "." }), text.split(separator: "\n").count)
            })
        #expect(log.count == counts.count)
        for line in log {
            #expect(counts[line.chunk] == line.kept, "\(line.chunk)")
            #expect(
                Double(line.right) >= PipelineConstants.reviewFewestRight * Double(line.hidden),
                "\(line.chunk)")
        }
    }

    @Test
    internal func `REQ-REV-6 every accepted answer of order and say names what it can name`()
        throws
    {
        // Reading fails for a line that is none, and for a chunk of `say` without its `.seen`.
        let path = PipelineConstants.reviewFolder
        _ = try LookAnswers.read(folder: Self.folder, path: path)
        _ = try SpellingAnswers.read(folder: Self.folder, path: path)
        for list in [ReviewList.order, .say] {
            for name in ReviewChunkName.accepted(list, in: Self.folder) {
                let answers: [SpellingAnswer] = try CategoryLines.read(
                    Self.folder.appendingPathComponent("\(name).jsonl"), path: "\(name)")
                for answer in answers {
                    let place = "\(name): \(answer.key)"
                    #expect(
                        answer.fingerprint.count == PipelineConstants.fingerprintDigits, "\(place)")
                    let kinds = answer.fixes.compactMap(\.kind) + answer.additions.map(\.kind)
                    #expect(kinds.allSatisfy { EntryKind(code: $0) != nil }, "\(place)")
                    // D-406: no text of the AI's is about a person.
                    #expect(
                        answer.fixes.allSatisfy { $0.kind != "person" || $0.detail == nil },
                        "\(place)")
                    for ipa in answer.additions.map(\.ipa) + [answer.ipa].compactMap(\.self) {
                        #expect((try? AmericanIPA(ipa))?.text == ipa, "\(place)")
                    }
                }
            }
        }
    }

    @Test(arguments: ["", "-order", "-say", "-looks"])
    internal func `REQ-REV-2 no example of the instructions is a word of the evaluation set`(
        _ list: String
    ) throws {
        let text = try String(
            contentsOf: Self.folder.appendingPathComponent("INSTRUCTIONS\(list).md"),
            encoding: .utf8)
        var examples: Set<String> = []
        for match in text.matches(of: try Regex(#"\*([^*\n]+)\*"#)) {
            examples.insert(String(match.output[1].substring ?? ""))
        }
        // The lines given: "number | spelling | what is known of it".
        for line in text.split(separator: "\n") {
            let cells = line.components(separatedBy: PipelineConstants.lineSeparator)
            if cells.count > 2, Int(cells[0]) != nil {
                examples.insert(cells[1])
            }
        }
        #expect(examples.count > 5)
        let words = try EvaluationSet.read(root: EvaluationTests.repository)
            .map { $0.record.spelling.lowercased() }
        let shared = Set(examples.map { $0.lowercased() }).intersection(words)
        #expect(shared.isEmpty, "\(shared)")
        // D-312: the AI's maker and its model have no place in what is asked.
        #expect(!text.contains("Anthropic") && !text.contains("Opus"))
    }
}
