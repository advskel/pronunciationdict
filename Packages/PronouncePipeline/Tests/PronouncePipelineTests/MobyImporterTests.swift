import Foundation
import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of the Moby importer, on lines cut from `mpron.txt` (`05` §3, D-178 to D-180).
internal struct MobyImporterTests {
    /// The importer's result on the fixture.
    ///
    /// - Returns: The result.
    /// - Throws: `PipelineError` when the fixture cannot be read.
    private static func result() throws -> ImportResult {
        try MobyImporter().importRows(from: Fixture.data("mpron.txt"), file: "mpron.txt")
    }

    /// The record of a spelling.
    ///
    /// - Parameter spelling: The spelling.
    /// - Returns: The record.
    /// - Throws: When there is none.
    private static func record(_ spelling: String) throws -> Record {
        try #require(try result().records.first { $0.spelling == spelling })
    }

    @Test
    internal func `D-178 the file is read as Mac Roman, its last line without LF too`() throws {
        let result = try Self.result()
        #expect(result.rowsRead == 25)
        #expect(try Self.record("Jesús").pronunciations.map(\.ipa) == ["hɛ ˈsus"])
        #expect(try Self.record("Cúcuta").kind == .name)
        #expect(result.rejects.contains { $0.text.hasPrefix("treble") })
    }

    @Test
    internal func `REQ-CONV-5 the marks give tags, and variants join one record`() throws {
        let abuse = try Self.record("abuse")
        #expect(abuse.pronunciations.map(\.ipa) == ["əˈbjus", "əˈbjuz"])
        #expect(abuse.pronunciations.map(\.tags) == [[.noun], [.verb]])
        #expect(try Self.record("ay").pronunciations[0].tags == [.interjection])
    }

    @Test
    internal func `REQ-CONV-5 an underscore in a headword is a space`() throws {
        #expect(try Self.record("bass horn").pronunciations.map(\.ipa) == ["ˈbæs ˈhɔɹn"])
        #expect(try Self.record("absinthe oil").pronunciations.map(\.ipa) == ["ˈæbsɪnθ ɔɪl"])
    }

    @Test
    internal func `D-180 capitalized headwords are names, others words`() throws {
        #expect(try Self.record("Aachen").kind == .name)
        #expect(try Self.record("AWOL").kind == .word)
        #expect(try Self.record("I'd").kind == .word)
        #expect(try Self.record("a'").kind == .word)
        #expect(MobyImporter.kind(of: "A-Bomb") == .name)
    }

    @Test
    internal func `REQ-IMP-2 foreign sounds and missing stress are rejected`() throws {
        let rejects = try Self.result().rejects
        let byLine = Dictionary(grouping: rejects) { String($0.text.prefix { $0 != " " }) }
            .mapValues { $0.map(\.reason) }
        #expect(byLine["Abailard"] == [.notation(.unreadableSymbol("A"))])
        #expect(byLine["aglow"] == [.notation(.invalid(.noPrimaryStress))])
        #expect(byLine["São_Francisco"] == [.notation(.unreadableSymbol("N"))])
    }

    @Test
    internal func `REQ-IMP-2 an unknown mark is rejected`() throws {
        let result = try MobyImporter().importRows(from: Data("lead/x l/E/d\r\n".utf8), file: "t")
        #expect(result.rejects.map(\.reason) == [.unknownTag("x")])
    }
}
