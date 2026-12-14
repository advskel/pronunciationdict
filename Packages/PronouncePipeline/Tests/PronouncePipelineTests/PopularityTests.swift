import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of the popularity figures (REQ-IDX-2, P-SRCH-7).
internal struct PopularityTests {
    @Test
    internal func `P-SRCH-7 the figure at ranks 1, 10, and 1,000, and past its floor`() {
        #expect(Popularity.figure(rank: 1) == 255)
        #expect(Popularity.figure(rank: 10) == 213)
        #expect(Popularity.figure(rank: 1_000) == 129)
        #expect(Popularity.figure(rank: 1_100_000) == 1)
        #expect(Popularity.figure(rank: 10_000_000) == 1)
        #expect(Popularity.figure(rank: 0) == 255)
    }

    @Test
    internal func `REQ-IDX-2 a key takes the highest figure among its entries`() throws {
        let result = try MergeFixture.merge(
            [
                try MergeFixture.name("misaki_gold", "Jordan", ["ˈdʒɔɹdən"]),
                try MergeFixture.word("misaki_gold", "jordan", ["ˈdʒɔɹdən"]),
                try MergeFixture.specific(
                    "wikipedia", "Jordan", .place, ["ˈdʒɔɹdən"], context: "Jordan"),
                try MergeFixture.name("misaki_gold", "Mary", ["ˈmɛɹi"]),
                try MergeFixture.name("misaki_gold", "Zelda", ["ˈzɛldə"]),
                try MergeFixture.word("misaki_gold", "lead", ["lid"]),
                try MergeFixture.word("misaki_gold", "zymurgy", ["ˈzaɪmɚdʒi"]),
            ],
            wordRanks: ["lead": 100, "jordan": 1_000_000])
        let popularity = Dictionary(
            uniqueKeysWithValues: result.searchKeys.map { ($0.key, $0.popularity) })
        #expect(popularity["jordan"] == 255)
        #expect(MergeFixture.entry(result, "Jordan", .name)?.detail == "surname and given name")
        #expect(popularity["mary"] == 255)
        #expect(popularity["lead"] == 171)
        #expect(popularity["zelda"] == 1)
        #expect(popularity["zymurgy"] == 1)
        let place = try MergeFixture.merge([
            try MergeFixture.specific(
                "wikipedia", "Xyzzy", .place, ["ˈzɪzi"], context: "Xyzzy, Utah")
        ])
        #expect(place.searchKeys.map(\.popularity) == [64, 64, 64])
    }
}
