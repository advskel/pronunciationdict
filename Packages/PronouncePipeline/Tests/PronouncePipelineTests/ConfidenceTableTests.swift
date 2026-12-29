import Foundation
import Testing

@testable import PronounceKit
@testable import PronouncePipeline

/// Tests that the confidence of each source, in `docs/spec/00-parameters.md` row P-CONF-3, is the
/// pipeline's, read from the real file (REQ-ARCH-6, R8-24).
internal struct ConfidenceTableTests {
    /// The sources' confidences of the spec's row: each code with its number.
    ///
    /// - Returns: The pairs, in the order of the row.
    /// - Throws: An error when the file cannot be read or has no such row.
    private static func table() throws -> [(code: String, confidence: Double)] {
        let file = EvaluationTests.repository.appendingPathComponent("docs/spec/00-parameters.md")
        let text = try String(contentsOf: file, encoding: .utf8)
        let row = try #require(text.split(separator: "\n").first { $0.hasPrefix("| P-CONF-3 | ") })
        let cell = try #require(row.dropFirst(2).dropLast(2).components(separatedBy: " | ").last)
        let alone = try #require(cell.components(separatedBy: ". Measured").first)
        return try alone.split(separator: ";").flatMap { group -> [(String, Double)] in
            let marks = CharacterSet(charactersIn: ",`.")
            let words = group.split(separator: " ").map { $0.trimmingCharacters(in: marks) }
            let number = try #require(words.last.flatMap { Double($0) })
            return words.dropLast().filter { $0 != "and" }.map { ($0, number) }
        }
    }

    @Test
    internal func `P-CONF-3 the confidence of each source alone is the spec's`() throws {
        let table = try Self.table()
        #expect(table.count == 11)
        for (code, confidence) in table {
            let source = SourceCode(rawValue: code)
            #expect(PipelineConstants.confidences[source] == confidence, "\(code)")
            #expect(PipelineConstants.sourceProfiles[source]?.confidence == confidence, "\(code)")
        }
        // The override list has P-CONF-1's, and nothing else is in the table.
        #expect(PipelineConstants.confidences.count == table.count + 1)
        #expect(PipelineConstants.confidences[PipelineConstants.override] == 1.0)
        #expect(PipelineConstants.agreementConfidence == 0.9)
    }
}
