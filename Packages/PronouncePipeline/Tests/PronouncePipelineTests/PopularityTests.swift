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
    internal func `P-SRCH-7 the figure is rounded to the nearest whole number (R1-52)`() {
        // 255 − 42 × log10(2) = 242.36 goes down, and 255 − 42 × log10(3) = 234.96 goes up, so
        // neither cutting the fraction off nor rounding up passes both.
        #expect(Popularity.figure(rank: 2) == 242)
        #expect(Popularity.figure(rank: 3) == 235)
        #expect(Popularity.figure(rank: 7) == 220)
        #expect(Popularity.figure(rank: 209_618) == 31)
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
                try MergeFixture.name("wiktionary", "Zelda", ["ˈzɛldə"]),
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

    @Test
    internal func `D-398 a plain entry of any kind has its spelling's own popularity`() throws {
        let sound = [
            try Pronunciation(
                ipa: "ˈpikətʃu",
                language: .americanEnglish,
                label: .common,
                sources: [SourceCode(rawValue: "generated")],
                confidence: 0.9
            )
        ]
        let names = NameLists(surnames: [], givenNames: [])
        let figure = { (kind: EntryKind, context: String) throws(EntryError) in
            Popularity.figure(
                of: try Entry(
                    spelling: "Pikachu", kind: kind, pronunciations: sound, context: context),
                names: names,
                wordRanks: ["pikachu": 100]
            )
        }
        #expect(try figure(.brand, "") == 171)
        #expect(try figure(.place, "") == 171)
        // Only the AI answers give it, and its context is its series.
        #expect(try figure(.fiction, "Pokémon") == 171)
        #expect(try figure(.brand, "Pikachu, Inc.") == 64)
        #expect(try figure(.name, "") == 1)
    }

    @Test
    internal func `D-423 a sourced fictional name has its spelling's rank, else the fixed one`()
        throws
    {
        let fiction = { (spelling: String, ipa: String) in
            try MergeFixture.specific("wikipedia", spelling, .fiction, [ipa], context: "Star Wars")
        }
        let result = try MergeFixture.merge(
            [try fiction("Jedi", "ˈdʒɛdaɪ"), try fiction("Kashyyyk", "kəˈʃik")],
            wordRanks: ["jedi": 100])
        #expect(result.searchKeys.map(\.popularity) == [171, 64])
    }

    @Test
    internal func `REQ-IDX-5 a key only AI names have is not listed`() throws {
        let result = try MergeFixture.merge([
            try MergeFixture.name("generated", "Woldu", ["ˈwoʊldu"]),
            try MergeFixture.word("generated", "simp", ["sɪmp"]),
            try MergeFixture.name("wiktionary", "Zelda", ["ˈzɛldə"]),
            try MergeFixture.name("generated", "Lima", ["ˈlaɪmə"]),
            try MergeFixture.specific(
                "wikipedia", "Lima", .place, ["ˈlimə"], context: "Lima, Ohio"),
        ])
        let unlisted = result.searchKeys.filter { !$0.isListed }.map(\.key)
        #expect(unlisted == ["woldu"])
    }

    @Test
    internal func `P-SRCH-11 an AI-only name is listed from popularity 80`() throws {
        // 255 − 42 × log10(rank) is 80 at rank 15,000, and 79 at rank 15,500.
        #expect(Popularity.figure(rank: 15_000) == PipelineConstants.listedNamePopularity)
        #expect(Popularity.figure(rank: 15_500) == PipelineConstants.listedNamePopularity - 1)
        let ranked = NameLists(
            surnames: [
                NameListEntry(name: "COMMON", rank: 15_000),
                NameListEntry(name: "SCARCE", rank: 15_500),
            ],
            givenNames: [])
        let merger = Merger(names: ranked, wordRanks: [:])
        let names = try merger.merge([
            try MergeFixture.name("generated", "Common", ["ˈkɑmən"]),
            try MergeFixture.name("generated", "Scarce", ["skɛɹs"]),
        ])
        #expect(names.searchKeys.map(\.isListed) == [true, false])
    }

    @Test
    internal func `REQ-IDX-5 a rare headword only its list's answers give is not listed (D-446)`()
        throws
    {
        let answers = [
            try MergeFixture.word("generated", "zorbine", ["ˈzɔɹbin"]),
            try MergeFixture.word("generated", "simp", ["sɪmp"]),
            try MergeFixture.word("generated", "vexillum", ["vɛkˈsɪləm"]),
            try MergeFixture.word("generated", "cannellini", ["ˌkænəˈlini"]),
            try MergeFixture.word("generated", "Naevia morbida", ["ˈniviə ˈmɔɹbɪdə"]),
        ]
        var merger = Merger(names: MergeFixture.names, wordRanks: ["cannellini": 90_000])
        merger.evidence = CategoryEvidence(
            ordinaryWords: [],
            chunks: AcceptedChunks(chunks: [
                (ChunkName(list: .words, number: 1), [answers[1].record]),
                // *simp* answers another list too, so it is listed.
                (ChunkName(list: .headwords, number: 1), answers.map(\.record)),
            ]),
            brands: [:]
        )
        // Wiktionary's *vexillum* is another source's.
        let result = try merger.merge(
            answers + [try MergeFixture.word("wiktionary", "vexillum", ["vɛkˈsɪləm"])])
        // The words cut out of a rare phrase are as rare (REQ-MRG-12).
        #expect(
            result.searchKeys.filter { !$0.isListed }.map(\.key)
                == ["morbida", "naevia", "naeviamorbida", "zorbine"])
        #expect(
            result.searchKeys.filter(\.isListed).map(\.key) == ["cannellini", "simp", "vexillum"])
    }
}
