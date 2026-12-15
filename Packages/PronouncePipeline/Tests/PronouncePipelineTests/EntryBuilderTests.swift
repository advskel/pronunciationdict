import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of the labels and the detail the merge gives an entry (REQ-MRG-4, REQ-MRG-8, D-111,
/// D-114, D-136).
internal struct EntryBuilderTests {
    /// A record of Peabody, Massachusetts with a detail.
    ///
    /// - Parameters:
    ///   - source: The source's code.
    ///   - detail: The detail.
    /// - Returns: The record with its source.
    /// - Throws: `RecordError` for a record that breaks a rule.
    private static func peabody(_ source: String, detail: String) throws -> SourcedRecord {
        MergeFixture.make(
            source,
            try Record(
                spelling: "Peabody",
                kind: .place,
                pronunciations: [RecordPronunciation(ipa: "ˈpibədi")],
                context: "Peabody, Massachusetts",
                detail: detail
            )
        )
    }

    @Test
    internal func `REQ-MRG-8 the detail comes from the highest-ranked source that has one (R1-52)`()
        throws
    {
        // VOA's detail is first in code-point order, and Wikipedia's source is ranked higher.
        let records = [
            try Self.peabody("voa", detail: "a region"),
            try Self.peabody("wikipedia", detail: "city in Essex County"),
            try MergeFixture.specific(
                "override", "Peabody", .place, ["ˈpibədi"], context: "Peabody, Massachusetts"),
        ]
        for order in [records, records.reversed()] {
            let result = try MergeFixture.merge(order)
            #expect(result.entries.map(\.entry.detail) == ["city in Essex County"])
        }
    }

    @Test
    internal func `REQ-MRG-8 two details from one source: the first by code point (R1-46)`()
        throws
    {
        let records = [
            try Self.peabody("wikipedia", detail: "town"),
            try Self.peabody("wikipedia", detail: "city in Essex County"),
            try Self.peabody("wikipedia", detail: "Town"),
        ]
        for order in [records, records.reversed()] {
            let result = try MergeFixture.merge(order)
            #expect(result.entries.map(\.entry.detail) == ["Town"])
        }
    }

    @Test
    internal func `REQ-MRG-4 labels from sources, AI answers, and the rest`() throws {
        let result = try MergeFixture.merge([
            try MergeFixture.labeled(
                try MergeFixture.specific(
                    "wikipedia", "Peabody", .place, ["ˈpibədi"], context: "Peabody, Massachusetts"),
                .local),
            try MergeFixture.specific(
                "voa", "Peabody", .place, ["ˈpibɑdi", "ˈpeɪbɑdi"], context: "Peabody, Massachusetts"
            ),
            try MergeFixture.word("generated", "zorbly", ["ˈzɔɹbli"]),
            try MergeFixture.word("generated", "flarn", ["flɑɹn"]),
            try MergeFixture.word("cmudict", "flarn", ["flɑɹn"]),
        ])
        let place = try #require(MergeFixture.entry(result, "Peabody", .place))
        #expect(place.pronunciations.map(\.label) == [.local, .common, .also])
        let zorbly = try #require(MergeFixture.entry(result, "zorbly", .word))
        #expect(zorbly.pronunciations[0].label == .aiAnswer)
        #expect(MergeFixture.entry(result, "flarn", .word)?.pronunciations[0].label == .common)
    }

    @Test
    internal func `D-111 common goes to the first pronunciation without a label`() throws {
        let result = try MergeFixture.merge([
            try MergeFixture.labeled(
                try MergeFixture.specific("override", "Saoirse", .name, ["ˈsɪɹʃə"], context: ""),
                .own),
            try MergeFixture.name("misaki_gold", "Saoirse", ["ˈsɔɹʃə"]),
        ])
        let name = try #require(MergeFixture.entry(result, "Saoirse", .name))
        #expect(name.pronunciations.map(\.label) == [.own, .common])
    }

    @Test
    internal func `D-114 of two labels sources set, the higher-ranked source's is kept`() throws {
        let sayHow = try MergeFixture.specific(
            "sayhow", "Ed Koch", .person, ["ɛd ˈkɑtʃ"], context: "Ed Koch")
        let wikipedia = try MergeFixture.specific(
            "wikipedia", "Ed Koch", .person, ["ɛd ˈkɑtʃ"], context: "Ed Koch")
        let result = try MergeFixture.merge([
            try MergeFixture.labeled(sayHow, .own), try MergeFixture.labeled(wikipedia, .local),
        ])
        let person = try #require(MergeFixture.entry(result, "Ed Koch", .person))
        #expect(person.pronunciations.map(\.label) == [.local])
    }
}
