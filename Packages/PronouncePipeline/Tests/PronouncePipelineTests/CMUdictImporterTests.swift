import Foundation
import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of the CMUdict importer, on lines cut from `cmudict.dict` (`05` §3, REQ-IMP-1, -2).
internal struct CMUdictImporterTests {
    /// The importer's result on the fixture.
    ///
    /// - Returns: The result.
    /// - Throws: `PipelineError` when the fixture cannot be read.
    private static func result() throws -> ImportResult {
        try CMUdictImporter().importRows(from: Fixture.data("cmudict.dict"), file: "cmudict.dict")
    }

    @Test
    internal func `REQ-IMP-1 variants join one record of valid American IPA`() throws {
        let result = try Self.result()
        #expect(result.rowsRead == 13)
        let lead = try #require(result.records.first { $0.spelling == "lead" })
        #expect(lead.pronunciations.map(\.ipa) == ["lɛd", "lid"])
        let because = try #require(result.records.first { $0.spelling == "because" })
        #expect(because.pronunciations.map(\.ipa) == ["bɪˈkɔz", "bɪˈkʌz", "bɪˈkɑz"])
        #expect(
            result.records.allSatisfy { record in
                record.pronunciations.allSatisfy { AmericanIPA.isValid($0.ipa) }
            })
    }

    @Test
    internal func `D-101 CMUdict's records are words in small letters`() throws {
        let records = try Self.result().records
        #expect(records.allSatisfy { $0.kind == .word && $0.spelling == $0.spelling.lowercased() })
        #expect(records.map(\.spelling).contains("a.m."))
        #expect(records.map(\.spelling).contains("'bout"))
        #expect(records.map(\.spelling).contains("able-bodied"))
    }

    @Test
    internal func `REQ-IMP-2 a line the reader refuses is rejected with its reason`() throws {
        let rejects = try Self.result().rejects
        #expect(rejects.map(\.location) == ["line 7", "line 11"])
        #expect(rejects.allSatisfy { $0.reason == .notation(.invalid(.noPrimaryStress)) })
        #expect(rejects[0].text == "accredit AH0 K R EH2 D AH0 T")
    }

    @Test
    internal func `REQ-IMP-2 a malformed line or an unknown symbol is rejected`() throws {
        let text = "lead\nlead(noun) L EH1 D\nzzz Q1 Z\n\naalborg AO1 L B AO0 R G # place, danish\n"
        let result = try CMUdictImporter().importRows(from: Data(text.utf8), file: "t")
        #expect(result.rowsRead == 4)
        #expect(
            result.rejects.map(\.reason) == [
                .malformedRow, .malformedRow, .notation(.unreadableSymbol("Q1")),
            ])
        #expect(result.rejects[2].reason.symbol == "Q1")
        #expect(result.records.map(\.spelling) == ["aalborg"])
    }

    @Test
    internal func `REQ-PIPE-3 a file that is not UTF-8 is refused`() {
        #expect(throws: PipelineError.self) {
            try CMUdictImporter().importRows(from: Data([0xFF, 0xFE, 0x00]), file: "t")
        }
    }

    @Test
    internal func `REQ-IMP-2 a file with CRLF line endings is read line by line (R1-21)`() throws {
        let text = "lead L EH1 D\r\nlead(2) L IY1 D\r\nzzz Q1 Z\r\n"
        let result = try CMUdictImporter().importRows(from: Data(text.utf8), file: "t")
        #expect(result.rowsRead == 3)
        #expect(result.records.first?.pronunciations.map(\.ipa) == ["lɛd", "lid"])
        #expect(result.rejects.map(\.location) == ["line 3"])
    }
}
