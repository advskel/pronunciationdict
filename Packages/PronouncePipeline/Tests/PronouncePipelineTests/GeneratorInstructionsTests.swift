import Foundation
import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of the generator's instructions, `data/generated/INSTRUCTIONS.md` (REQ-GEN-3, D-295).
internal struct GeneratorInstructionsTests {
    /// The instructions' path from the repository's root.
    private static let path = "data/generated/INSTRUCTIONS.md"

    /// The fence that opens the worked examples' answers.
    private static let answersFence = "```json"

    /// The fence that closes a block.
    private static let fence = "```"

    /// The worked examples' answers: the lines of the last JSON block.
    ///
    /// - Returns: The record lines.
    /// - Throws: An error if the file cannot be read.
    private static func exampleLines() throws -> [String] {
        let text = try String(
            contentsOf: EvaluationTests.repository.appendingPathComponent(path), encoding: .utf8)
        let block = text.components(separatedBy: answersFence).last ?? ""
        let body = block.components(separatedBy: fence).first ?? ""
        return body.split(separator: "\n").map(String.init)
    }

    @Test
    internal func `REQ-GEN-3 the worked examples are valid records and no evaluation item`() throws
    {
        let lines = try Self.exampleLines()
        #expect(lines.count > 1)
        let items = try EvaluationSet.read(root: EvaluationTests.repository)
        let itemKeys = Set(items.map { SpellingKeys.searchKey($0.record.spelling) })
        for line in lines {
            // Each is a record as the checks of `08` §1 read it, and valid as written.
            let record = try RecordReader.read(line)
            #expect(try AnswerCheck.check([record], query: record.spelling) == [record])
            // D-295: no example is a word of the evaluation set.
            #expect(
                !itemKeys.contains(SpellingKeys.searchKey(record.spelling)),
                "\(record.spelling) is an evaluation item")
        }
    }
}
