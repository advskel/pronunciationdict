import Foundation
import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of `SayHowImporter`, on an archive of items cut from M1's page (`05` §3, D-170,
/// D-176).
internal struct SayHowImporterTests {
    /// The importer's result on the fixture archive.
    ///
    /// - Returns: The result.
    /// - Throws: `PipelineError` when the fixture cannot be read.
    private static func result() throws -> ImportResult {
        try SayHowImporter().importRows(
            from: Fixture.data("sayhow-snapshot.tar.gz"), file: "sayhow-snapshot.tar.gz")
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
    internal func `REQ-IMP-1 every plain list item is read, menus left out`() throws {
        let result = try Self.result()
        #expect(result.rowsRead == 19)
        #expect(!result.records.contains { $0.context.contains("Not an entry") })
        #expect(result.records.allSatisfy { $0.kind == .person })
        #expect(
            result.records.allSatisfy { record in
                record.pronunciations.allSatisfy { AmericanIPA.isValid($0.ipa) }
            })
    }

    @Test
    internal func `REQ-IMP-4 the spelling is the part pronounced, the context First Last`() throws {
        let picoult = try Self.record("Jodi Picoult")
        #expect(picoult.spelling == "Picoult")
        #expect(picoult.pronunciations.map(\.ipa) == ["piˈkoʊ"])
        #expect(try Self.record("Cecil Adams").spelling == "Cecil")
        #expect(try Self.record("Mikhail Gorbachev").spelling == "Mikhail Gorbachev")
    }

    @Test
    internal func `D-197 a stray character after the parenthesis is trimmed`() throws {
        let plain = try SayHowImporter.record(from: "Picoult, Jodi (PĒ-kō)")
        #expect(try SayHowImporter.record(from: "Picoult, Jodi (PĒ-kō)\u{F020}") == plain)
        #expect(try SayHowImporter.record(from: "Picoult, Jodi (PĒ-kō)_") == plain)
        #expect(try SayHowImporter.record(from: "Picoult, Jodi (PĒ-kō) \u{F020}") == plain)
    }

    @Test
    internal func `D-196 more pieces than words are joined for one word, refused otherwise`()
        throws
    {
        let bono = try SayHowImporter.record(from: "Bono (BAH nō)")
        #expect(bono.pronunciations.map(\.ipa) == [try SayHowReader.read("BAH-nō").text])
        #expect(throws: RejectReason.nothingFits) {
            try SayHowImporter.record(from: "Picoult, Jodi (JŌ dee pē kō)")
        }
    }

    @Test
    internal func `D-169 a two-word name never takes a one-word pronunciation`() throws {
        #expect(try Self.record("Sean Penn").spelling == "Sean")
    }

    @Test
    internal func `D-176 the names are cleaned`() throws {
        #expect(try Self.record("Alfonse D'Amato").spelling == "D'Amato")
        #expect(try Self.record("Jeff Bezos").spelling == "Bezos")
        #expect(try Self.record("Roy Blount Jr.").spelling == "Blount")
        #expect(try Self.record("Bono").spelling == "Bono")
        #expect(try Self.record("Robert De Niro").spelling == "De Niro")
    }

    @Test
    internal func `D-175 hw reads as w and Juan fits it`() throws {
        let juan = try Self.record("Juan Canas")
        #expect(juan.spelling == "Juan Canas")
        #expect(juan.pronunciations.map(\.ipa) == ["ˈwɑn ˈkɑnjɑs"])
    }

    @Test
    internal func `REQ-IMP-1 an item split into spans reads as its text`() throws {
        #expect(try Self.record("Xavier Becerra").pronunciations.map(\.ipa) == ["hɑviˈjɛɹ bɛˈsɛɹə"])
        #expect(try Self.record("Maisie Hirono").spelling == "Hirono")
    }

    @Test
    internal func `REQ-IMP-2 rows that cannot be read are rejected with their reasons`() throws {
        let rejects = try Self.result().rejects
        let reasons = Dictionary(grouping: rejects) { String($0.text.prefix { $0 != " " }) }
            .mapValues { $0.map(\.reason) }
        #expect(reasons["Alland,"] == [.unreadableName])
        #expect(reasons["Goethe,"] == [.notation(.unreadableSymbol("û"))])
        #expect(reasons["Rollins,"] == [.malformedRow])
        #expect(reasons["Givenchy,"] == [.malformedRow])
        #expect(reasons["Dujardin,"] == [.malformedRow])
        #expect(rejects.count == 5)
    }

    @Test
    internal func `REQ-IMP-2 an empty respelling and a name no part of fits are rejected`() {
        #expect(throws: RejectReason.noRespelling) {
            try SayHowImporter.record(from: "Picoult, Jodi ( )")
        }
        // REQ-IMP-4: neither "Jodi" nor "Picoult" can be /ˈdʒɑnz/.
        #expect(throws: RejectReason.nothingFits) {
            try SayHowImporter.record(from: "Picoult, Jodi (JONZ)")
        }
    }

    @Test
    internal func `D-170 an archive without the page is refused`() throws {
        #expect(throws: PipelineError.self) {
            try SayHowImporter().importRows(
                from: Fixture.data("voa-snapshot.tar.gz"), file: "voa-snapshot.tar.gz")
        }
    }
}
