import Foundation
import Testing

@testable import PronounceStore

/// Tests that the values of `StoreConstants` that a spec table gives are the table's, read from
/// the real file (REQ-ARCH-6, R8-24).
internal struct StoreConstantsTests {
    @Test
    internal func `P-CONF-3 a rare name leaves out the confidence of an AI answer`() throws {
        let file = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("docs/spec/00-parameters.md")
        let text = try String(contentsOf: file, encoding: .utf8)
        let row = try #require(text.split(separator: "\n").first { $0.hasPrefix("| P-CONF-3 | ") })
        let group = try #require(row.split(separator: ";").first { $0.contains("`generated`") })
        let number = try #require(group.split(separator: " ").last.flatMap { Double($0) })
        #expect(StoreConstants.rareNameConfidence == number)
        #expect(StoreConstants.schemaVersion == 5)
    }
}
