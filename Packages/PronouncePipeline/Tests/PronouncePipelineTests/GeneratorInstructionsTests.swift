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

    /// The instructions' text.
    ///
    /// - Returns: The text.
    /// - Throws: An error if the file cannot be read.
    private static func instructions() throws -> String {
        try String(
            contentsOf: EvaluationTests.repository.appendingPathComponent(path), encoding: .utf8)
    }

    /// The spellings of every example, prose included (D-365): in italics, in backticks, in the
    /// lines given, and in the records; a line "spelling | context" gives both parts.
    ///
    /// - Parameter text: The instructions' text.
    /// - Returns: The spellings.
    /// - Throws: An error if a pattern cannot be made.
    private static func exampleSpellings(in text: String) throws -> Set<String> {
        var spellings: [String] = []
        for regex in [try Regex(#"\*([^*\n]+)\*"#), try Regex(#"`([^`\n]+)`"#)] {
            for match in text.matches(of: regex) {
                spellings.append(String(match.output[1].substring ?? ""))
            }
        }
        for (index, block) in text.components(separatedBy: fence).enumerated()
        where !index.isMultiple(of: 2) {
            for line in block.split(separator: "\n").map(String.init) {
                spellings.append((try? RecordReader.read(line))?.spelling ?? line)
            }
        }
        return Set(
            spellings.flatMap { spelling in
                spelling.components(separatedBy: PipelineConstants.lineSeparator)
            })
    }

    /// The IPA of every example: the records' pronunciations, what stands in brackets, and the
    /// word after an italic spelling, such as *banana* bəˈnænə.
    ///
    /// - Parameter text: The instructions' text.
    /// - Returns: The IPA texts, with some prose that matches no pronunciation.
    /// - Throws: An error if a pattern cannot be made.
    private static func exampleIPA(in text: String) throws -> Set<String> {
        var ipa: Set<String> = []
        for line in text.split(separator: "\n") {
            if let record = try? RecordReader.read(String(line)) {
                ipa.formUnion(record.pronunciations.map(\.ipa))
            }
        }
        for match in text.matches(of: try Regex(#"\(([^()\n]+)\)|\*\s+([^\s*,.]+)"#)) {
            ipa.formUnion([1, 2].compactMap { match.output[$0].substring }.map(String.init))
        }
        return ipa
    }

    /// The respellings the instructions give, such as "LET-us": hyphened words with a capital.
    ///
    /// - Parameter text: The instructions' text.
    /// - Returns: The respellings.
    /// - Throws: An error if the pattern cannot be made.
    private static func exampleRespellings(in text: String) throws -> Set<String> {
        let respelled = try Regex(#"\b[A-Za-z]*[A-Z][A-Za-z]*(?:-[A-Za-z]+)+\b"#)
        return Set(text.matches(of: respelled).map { String(text[$0.range]) })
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

    @Test
    internal func `D-365 no example of the instructions, prose included, gives a test item`()
        throws
    {
        let items = try EvaluationSet.read(root: EvaluationTests.repository)
        let text = try Self.instructions()
        let spellings = try Self.exampleSpellings(in: text)
        let givenRespellings = try Self.exampleRespellings(in: text)
        #expect(givenRespellings.contains("LET-us"))
        #expect(spellings.contains("Red Sox"))
        #expect(spellings.contains("Wenatchee, Washington"))
        let itemKeys = Set(items.map { SpellingKeys.searchKey($0.record.spelling) })
        for spelling in spellings {
            #expect(!itemKeys.contains(SpellingKeys.searchKey(spelling)), "\(spelling)")
        }
        let accepted = items.flatMap(\.accepted)
        let respellings = Set(accepted.map { RespellingConverter.respell($0).text })
        // Version 2's "PEE-buh-dee" answered the item Peabody (R4-6).
        #expect(respellings.contains("PEE-buh-dee"))
        for respelling in givenRespellings {
            #expect(!respellings.contains(respelling), "\(respelling) answers a test item")
        }
        let answers = Set(accepted.map(\.text))
        for ipa in try Self.exampleIPA(in: text) {
            #expect(!answers.contains(ipa), "\(ipa) answers a test item")
        }
    }
}
