import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of entries titled with their spelling, which are the plain entry of their kind, and of
/// plain entries that say no more than their kind (REQ-CAT-5, REQ-IDX-3, D-427).
internal struct CategoryTitledTests {
    /// A record of a guide, titled with its spelling.
    ///
    /// - Parameters:
    ///   - source: The guide.
    ///   - spelling: The spelling.
    ///   - kind: The kind.
    ///   - ipa: The pronunciation.
    ///   - detail: The description.
    /// - Returns: The record.
    /// - Throws: `RecordError` for a bad record.
    private static func titled(
        _ source: String, _ spelling: String, _ kind: EntryKind, _ ipa: String, detail: String
    ) throws -> SourcedRecord {
        MergeFixture.make(
            source,
            try Record(
                spelling: spelling,
                kind: kind,
                pronunciations: [RecordPronunciation(ipa: ipa)],
                context: spelling,
                detail: detail,
                isFromOverrideList: false
            ))
    }

    @Test
    internal func `D-427 an entry titled with the spelling is the plain one of its kind (Nepal)`()
        throws
    {
        let result = try CategoryFixture.merge(
            [
                try Self.titled(
                    "wikipedia", "Nepal", .place, "nəˈpɔl", detail: "Country in South Asia"),
                try MergeFixture.word("misaki_gold", "Nepal", ["ˌneɪˈpɑl"]),
                try MergeFixture.word("cmudict", "nepal", ["nəˈpɔl"]),
            ],
            "Nepal",
            [CategoryFixture.meaning(.place, "ˌneɪˈpɑl")]
        )
        // One entry, and so one card, with Wikipedia's description and its sound first.
        #expect(CategoryFixture.lines(result) == ["Nepal: place, Country in South Asia"])
        let nepal = try #require(result.entries.first?.entry)
        #expect(nepal.pronunciations.map(\.ipa) == ["nəˈpɔl", "ˌneɪˈpɑl"])
        #expect(nepal.pronunciations.first?.sources.map(\.rawValue) == ["wikipedia", "cmudict"])
    }

    @Test
    internal func `D-427 VOA's country gives way to a description, and to two dictionaries`()
        throws
    {
        let result = try CategoryFixture.merge(
            [
                try Self.titled("voa", "Porsche", .brand, "ˈpɔɹʃɛ", detail: "Germany"),
                try MergeFixture.word("wiktionary", "Porsche", ["ˈpɔɹʃə"]),
                try MergeFixture.word("cmudict", "porsche", ["ˈpɔɹʃə"]),
            ],
            "Porsche",
            [CategoryFixture.meaning(.brand, "ˈpɔɹʃə", detail: "German sports car maker")]
        )
        #expect(CategoryFixture.lines(result) == ["Porsche: brand, German sports car maker (AI)"])
        #expect(
            result.entries.first?.entry.pronunciations.map(\.ipa) == ["ˈpɔɹʃə", "ˈpɔɹʃɛ"])
    }

    @Test
    internal func `D-427 a plain place without a description comes after the others (Memphis)`()
        throws
    {
        let records = [
            try MergeFixture.specific(
                "wikipedia", "Memphis", .place, ["ˈmɛmfɪs"], context: "Memphis, Tennessee"),
            try MergeFixture.word("misaki_gold", "Memphis", ["ˈmɛmpfəs"]),
        ]
        let bare = try CategoryFixture.merge(
            records, "Memphis", [CategoryFixture.meaning(.place, "ˈmɛmpfəs")])
        #expect(
            CategoryFixture.lines(bare) == [
                "Memphis: place, Memphis, Tennessee", "Memphis: place",
            ])
        // With one, the answer names another place, which most people mean.
        let described = try CategoryFixture.merge(
            records,
            "Memphis",
            [CategoryFixture.meaning(.place, "ˈmɛmpfəs", detail: "Ancient city in Egypt")])
        #expect(
            CategoryFixture.lines(described) == [
                "Memphis: place, Ancient city in Egypt (AI)", "Memphis: place, Memphis, Tennessee",
            ])
    }
}
