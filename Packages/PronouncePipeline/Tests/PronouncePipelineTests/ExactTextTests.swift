import PronounceKit
import PronounceStore
import Testing

@testable import PronouncePipeline

/// Tests that the merge compares text by its Unicode scalars, not as Swift's `==` does (R1-47).
internal struct ExactTextTests {
    /// "Café" with a composed é (U+00E9).
    private static let composed = "Caf\u{00E9}"

    /// "Café" with e and a combining acute accent (U+0301), which `==` calls equal to the other.
    private static let decomposed = "Cafe\u{0301}"

    /// Every order of three records.
    ///
    /// - Parameter records: Three records.
    /// - Returns: The six orders.
    private static func orders(of records: [SourcedRecord]) -> [[SourcedRecord]] {
        [[0, 1, 2], [0, 2, 1], [1, 0, 2], [1, 2, 0], [2, 0, 1], [2, 1, 0]].map { order in
            order.map { records[$0] }
        }
    }

    @Test
    internal func `REQ-MRG-1 equal text has the same scalars, and hashes alike (R1-47)`() {
        #expect(Self.composed == Self.decomposed)
        #expect(ExactText(Self.composed) != ExactText(Self.decomposed))
        #expect(ExactText(Self.composed) == ExactText("Caf\u{00E9}"))
        #expect(Set([Self.composed, Self.decomposed].map(ExactText.init)).count == 2)
        #expect(Set([Self.composed, "Caf\u{00E9}"].map(ExactText.init)).count == 1)
        let one = EntryID(mergeKey: "cafe", kind: .topic, context: Self.composed)
        let other = EntryID(mergeKey: "cafe", kind: .topic, context: Self.decomposed)
        #expect(one != other)
        #expect(one == EntryID(mergeKey: "cafe", kind: .topic, context: "Caf\u{00E9}"))
        #expect(one != EntryID(mergeKey: "cafe", kind: .place, context: Self.composed))
        #expect(Set([one, other, one]).count == 2)
    }

    @Test
    internal func `REQ-MRG-1 contexts that differ only in normal form are two entries (R1-47)`()
        throws
    {
        let records = [
            try MergeFixture.specific(
                "wikipedia", "Quebec", .place, ["kwɪˈbɛk"], context: "Qu\u{00E9}bec, Quebec"),
            try MergeFixture.specific(
                "voa", "Quebec", .place, ["kəˈbɛk"], context: "Que\u{0301}bec, Quebec"),
        ]
        let forward = try MergeFixture.merge(records)
        #expect(try MergeFixture.merge(records.reversed()) == forward)
        // The decomposed context comes first: e (U+0065) is before é (U+00E9) (REQ-IDX-3).
        #expect(forward.entries.map(\.entry.context.unicodeScalars.count) == [15, 14])
        #expect(forward.entries.map(\.entry.pronunciations.count) == [1, 1])
    }

    @Test
    internal func `REQ-IDX-3 spellings that differ only in normal form sort one way (R1-47)`()
        throws
    {
        // Before the fix the three had no consistent order: the first two compared by context,
        // each of them against the third by code point, and six input orders gave three results.
        let records = [
            try MergeFixture.specific(
                "wikipedia", Self.composed, .place, ["kæˈfeɪ"], context: "A"),
            try MergeFixture.specific(
                "wikipedia", Self.decomposed, .place, ["kæˈfeɪ"], context: "B"),
            try MergeFixture.specific(
                "wikipedia", "Cafe\u{0302}", .place, ["kæˈfeɪ"], context: "C"),
        ]
        for order in Self.orders(of: records) {
            let result = try MergeFixture.merge(order)
            #expect(result.entries.map(\.entry.context) == ["B", "C", "A"])
        }
    }

    @Test
    internal func `REQ-MRG-8 a spelling in two normal forms keeps one of them (R1-47)`() throws {
        let records = [
            try MergeFixture.word("wiktionary", Self.composed, ["kæˈfeɪ"]),
            try MergeFixture.word("wiktionary", Self.decomposed, ["kæˈfeɪ"]),
        ]
        for order in [records, records.reversed()] {
            let result = try MergeFixture.merge(order)
            let spellings = result.entries.map(\.entry.spelling)
            // D-106: the first in code-point order, whichever arrived first.
            #expect(spellings.map(ExactText.init) == [ExactText(Self.decomposed)])
        }
    }
}
