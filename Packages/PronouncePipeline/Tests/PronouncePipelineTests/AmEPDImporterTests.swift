import Foundation
import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of the AmEPD importer, on lines cut from its file `cmudict` (`05` §3, D-98 to D-101).
internal struct AmEPDImporterTests {
    /// The importer's result on the fixture.
    ///
    /// - Returns: The result.
    /// - Throws: `PipelineError` when the fixture cannot be read.
    private static func result() throws -> ImportResult {
        try AmEPDImporter().importRows(from: Fixture.data("amepd-cmudict"), file: "cmudict")
    }

    /// The record of a spelling and kind.
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - kind: The kind.
    /// - Returns: Each pronunciation with its tags' codes.
    /// - Throws: An error when there is no such record.
    private static func prons(_ spelling: String, _ kind: EntryKind = .word) throws -> [String:
        [String]]
    {
        let record = try #require(
            try result().records.first { $0.spelling == spelling && $0.kind == kind })
        return Dictionary(
            uniqueKeysWithValues: record.pronunciations.map { ($0.ipa, $0.tags.map(\.code)) })
    }

    @Test
    internal func `REQ-IMP-1 header lines are left out and usage values become tags`() throws {
        let result = try Self.result()
        #expect(result.rowsRead == 54)
        #expect(
            try Self.prons("lead") == ["lɛd": ["noun", "usage:metal"], "lid": ["noun", "verb"]])
        #expect(
            try Self.prons("bass") == [
                "beɪs": ["noun", "usage:sound", "adjective"], "bæs": ["noun", "usage:fish"],
            ])
    }

    @Test
    internal func `D-98 AmEPD's tags map to P-ENT-3's`() throws {
        #expect(
            try Self.prons("aged") == [
                "eɪdʒd": ["preposition", "verb"], "ˈeɪdʒɪd": ["adjective", "noun"],
            ])
        #expect(try Self.prons("beloved")["bɪˈlʌvɪd"] == ["adjective"])
        #expect(try Self.prons("beloved")["bɪˈlʌvd"] == ["noun", "adjective", "verb"])
        #expect(try Self.prons("bathed").values.allSatisfy { $0 == ["past"] })
        #expect(
            try Self.prons("nice") == ["naɪs": ["verb", "adjective", "adverb", "interjection"]])
        #expect(try Self.prons("me")["mi"] == ["pronoun", "determiner"])
        #expect(try Self.prons("de")["də"] == ["determiner", "preposition"])
        #expect(
            try Self.prons("the") == [
                "ði": ["determiner", "usage:prevocalic", "usage:stressed"],
                "ðə": ["determiner", "usage:unstressed"],
            ])
    }

    @Test
    internal func `D-99 a person's-name mark makes a name and a place or company is rejected`()
        throws
    {
        #expect(try Self.prons("aoife", .name) == ["ˈifə": []])
        #expect(try Self.prons("angelica", .name).keys.sorted() == ["ænˈdʒɛlɪkə"])
        #expect(try Self.prons("angelica").keys.sorted() == ["ˈændʒəˌlikə"])
        #expect(try Self.prons("maria", .name) == ["məˈɹiə": ["noun"]])
        let rejects = try Self.result().rejects
        let places = rejects.filter { $0.reason == .namesPlaceOrCompany }
        #expect(places.map(\.text).map { $0.prefix(12) } == ["NESTLE(noun)", "NICE(noun)  "])
    }

    @Test
    internal func `D-100 a row only for other varieties of English is skipped`() throws {
        let skipped = try Self.result().rejects.filter { $0.reason == .otherVarietyOfEnglish }
        #expect(
            skipped.map { $0.text.prefix(9) } == [
                "ALUMINIUM", "DE(verb) ", "SPOOF(nou", "SPOOF(ver",
            ])
        #expect(try Self.prons("consult")["ˈkɑnsəlt"] == ["noun"])
        #expect(try Self.prons("color").keys.sorted() == ["ˈkʌlɚ"])
        #expect(try Self.prons("spoof").keys.sorted() == ["spuf"])
    }

    @Test
    internal func `D-101 AmEPD's capitals are lowered, accents kept`() throws {
        let spellings = try Self.result().records.map(\.spelling)
        #expect(spellings.contains("caitríona"))
        #expect(spellings.allSatisfy { $0 == $0.lowercased() })
    }

    @Test
    internal func `REQ-IMP-2 unreadable rows are rejected with their reasons`() throws {
        let rejects = try Self.result().rejects
        let noStress = RejectReason.notation(.invalid(.noPrimaryStress))
        #expect(rejects.contains { $0.text.hasPrefix("MHM") && $0.reason == noStress })
        #expect(rejects.contains { $0.text.hasPrefix("THRENOS") && $0.reason.symbol == "-" })
        let text = """
            LEAD(gerund)  L IY1 D
            LEAD
            BAD  L EH1 D #@@{ "usage": 3 }@@
            ODD  AA1 D #@@{ "name": "pet" }@@
            """
        let result = try AmEPDImporter().importRows(from: Data(text.utf8), file: "t")
        #expect(
            result.rejects.map(\.reason) == [
                .unknownTag("gerund"), .malformedRow, .malformedRow, .unknownTag("name: pet"),
            ])
        #expect(throws: PipelineError.self) {
            try AmEPDImporter().importRows(from: Data([0xFF]), file: "t")
        }
    }
}
