import Foundation
import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of the VOA importer, on an archive of pages cut from M1's snapshot (`05` §3, D-170 to
/// D-177).
internal struct VOAImporterTests {
    /// The size of a tar block.
    private static let blockSize = 512

    /// Where a tar header's size field starts.
    private static let sizeOffset = 124

    /// Where a tar header's type flag is.
    private static let typeOffset = 156

    /// How many octal digits a size field holds.
    private static let sizeDigits = 11

    /// The importer's result on the fixture archive.
    ///
    /// - Returns: The result.
    /// - Throws: `PipelineError` when the fixture cannot be read.
    private static func result() throws -> ImportResult {
        try VOAImporter().importRows(
            from: Fixture.data("voa-snapshot.tar.gz"), file: "voa-snapshot.tar.gz")
    }

    /// The record of a context.
    ///
    /// - Parameter context: The context.
    /// - Returns: The record.
    /// - Throws: When there is none.
    private static func record(_ context: String) throws -> Record {
        try #require(try result().records.first { $0.context == context })
    }

    /// A compressed archive of regular files.
    ///
    /// - Parameter files: Each file's path and text.
    /// - Returns: The archive, gzip-compressed, with its two closing blocks.
    /// - Throws: `PipelineError` when it cannot be compressed.
    private static func archive(_ files: [(path: String, text: String)]) throws -> Data {
        var tar: [UInt8] = []
        for (path, text) in files {
            let body = Array(text.utf8)
            var header = [UInt8](repeating: 0, count: blockSize)
            header.replaceSubrange(0..<path.utf8.count, with: Array(path.utf8))
            let size = String(body.count, radix: 8)
            let field = String(repeating: "0", count: sizeDigits - size.count) + size
            header.replaceSubrange(sizeOffset..<(sizeOffset + sizeDigits), with: Array(field.utf8))
            header[typeOffset] = UInt8(ascii: "0")
            tar += header + body
            tar += [UInt8](repeating: 0, count: (blockSize - body.count % blockSize) % blockSize)
        }
        tar += [UInt8](repeating: 0, count: blockSize * 2)
        return try GzipWriter.gzip(Data(tar))
    }

    @Test
    internal func `D-177 only the detail pages are read`() throws {
        let result = try Self.result()
        #expect(result.rowsRead == 11)
        #expect(
            result.records.allSatisfy { record in
                record.pronunciations.allSatisfy { AmericanIPA.isValid($0.ipa) }
            })
    }

    @Test
    internal func `D-171 names in capitals take their capitals`() throws {
        let abbas = try Self.record("Ferhat Abbas")
        #expect(abbas.spelling == "Ferhat Abbas")
        #expect(abbas.pronunciations.map(\.ipa) == ["fɛɹˈhɑt ɑˈbɑs"])
        #expect(try Self.record("Mohammed Sadeq Al-Sadr").kind == .person)
    }

    @Test
    internal func `D-172 kinds by comma and by words`() throws {
        #expect(try Self.record("Ferhat Abbas").kind == .person)
        #expect(try Self.record("Xi Jinping").kind == .person)
        #expect(try Self.record("Robben Island").kind == .person)
        #expect(try Self.record("Qatar").kind == .topic)
        #expect(try Self.record("Ramadan").kind == .topic)
    }

    @Test
    internal func `D-177 the region is the detail, and a page without one has none`() throws {
        #expect(try Self.record("Xi Jinping").detail == "China")
        #expect(try Self.record("Ramadan").detail == nil)
    }

    @Test
    internal func `REQ-IMP-4 the spelling is the part of the name pronounced`() throws {
        #expect(try Self.record("Robben Island").spelling == "Robben")
    }

    @Test
    internal func `D-174 a capitalized syllable without a vowel adds no stress`() throws {
        #expect(try Self.record("Riad Turk").pronunciations.map(\.ipa) == ["ɹiˈɑd ˈtɝk"])
    }

    @Test
    internal func `REQ-IMP-2 pages that cannot be read are rejected with their reasons`() throws {
        let reasons = try Self.result().rejects.map(\.reason)
        #expect(reasons.contains(.noRespelling))
        #expect(reasons.contains(.notation(.mixedCaseSyllable("ZHAH(n)"))))
        // D-196: "DEN iss / SHMY hall" has more pieces than "Denys Shmyhal" has words.
        #expect(reasons.filter { $0 == .nothingFits }.count == 2)
        #expect(reasons.count == 4)
    }

    @Test
    internal func `REQ-IMP-2 a page, a name, and a name no part fits are each rejected`()
        throws
    {
        let pages = try Self.archive([
            ("voa/2026-12-12/detail/1.html", "<html><body><p>No heading</p></body></html>"),
            ("voa/2026-12-12/detail/2.html", "<h3>ABBAS, (FERHAT)</h3><h2>Q</h2><p>ah-BAHSS</p>"),
            ("voa/2026-12-12/detail/3.html", "<h3>QATAR</h3><h2>Q</h2><p>JOHNZ</p>"),
        ])
        let result = try VOAImporter().importRows(from: pages, file: "made.tar.gz")
        #expect(result.rowsRead == 3 && result.records.isEmpty)
        #expect(result.rejects.map(\.reason) == [.malformedRow, .unreadableName, .nothingFits])
        #expect(
            result.rejects.map(\.location) == ["detail/1.html", "detail/2.html", "detail/3.html"])
    }

    @Test
    internal func `D-366 a hyphen between spaces in a respelling is a hyphen inside a word`() throws
    {
        let page = VOAPage(name: "DE GAULLE, CHARLES", respelling: "SHAHRL duh - GOHL", region: "")
        let record = try VOAImporter.record(from: page)
        #expect(record.context == "Charles De Gaulle")
        #expect(record.spelling == "Charles De Gaulle")
        #expect(record.pronunciations.map(\.ipa) == ["ˈʃɑɹl dəˈɡoʊl"])
    }
}
