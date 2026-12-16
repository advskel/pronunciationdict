import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of the VOA importer, on an archive of pages cut from M1's snapshot (`05` §3, D-170 to
/// D-177).
internal struct VOAImporterTests {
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
}
