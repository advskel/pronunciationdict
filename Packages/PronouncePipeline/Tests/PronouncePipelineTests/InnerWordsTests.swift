import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of the words cut out of longer names (REQ-MRG-12, D-401).
internal struct InnerWordsTests {
    @Test
    internal func `D-401 a word only a longer name has gets an entry with its part of the sound`()
        throws
    {
        let result = try MergeFixture.merge([
            try MergeFixture.name("generated", "Daario Naharis", ["ˈdɑɹioʊ nəˈhɑɹɪs"]),
            try MergeFixture.word("cmudict", "naharis", ["nəˈhɑɹɪs"]),
        ])
        let daario = try #require(MergeFixture.entry(result, "Daario", .name))
        #expect(daario.pronunciations.map(\.ipa) == ["ˈdɑɹioʊ"])
        #expect(daario.detail == "part of Daario Naharis")
        #expect(!daario.isDetailFromAI)
        #expect(daario.pronunciations.map(\.label) == [.aiAnswer])
        #expect(daario.pronunciations.first?.reviewed == false)
        // P-CONF-5: 0.7 of the AI answers' 0.90.
        #expect(abs((daario.pronunciations.first?.confidence ?? 0) - 0.63) < 0.001)
        #expect(result.innerWords == 1)
        #expect(result.searchKeys.contains { $0.key == "daario" })
    }

    @Test
    internal func `REQ-MRG-12 D-495 a well-known person of the AI gives no word and is not listed`()
        throws
    {
        let name = "Akhsarbek Abaev"
        let other = "Benedikt Orlovac"
        var merger = Merger(names: MergeFixture.names, wordRanks: [:])
        merger.evidence.knownPeople = [ExactText(SpellingKeys.mergeKey(name))]
        let result = try merger.merge([
            try MergeFixture.specific(
                "generated", name, .person, ["ɑkˌsɑɹbɛk ɑˈbaɪəf"], context: name),
            try MergeFixture.name("generated", "Abaev", ["əˈbɑjɛf"]),
            // A person of the older lists still gives words, and is listed.
            try MergeFixture.specific(
                "generated", other, .person, ["ˈbɛnəˌdɪkt ˈɔɹləˌvɑts"], context: other),
        ])
        let abaev = try #require(MergeFixture.entry(result, "Abaev", .name))
        #expect(abaev.pronunciations.map(\.ipa) == ["əˈbɑjɛf"])
        #expect(abaev.detail == nil)
        #expect(MergeFixture.entry(result, "Akhsarbek", .name) == nil)
        #expect(result.searchKeys.first { $0.key == "akhsarbekabaev" }?.isListed == false)
        #expect(MergeFixture.entry(result, "Orlovac", .name) != nil)
        #expect(result.searchKeys.first { $0.key == "benediktorlovac" }?.isListed == true)
    }

    @Test
    internal func `D-401 the best source's longer name gives the kind, and all give the sound`()
        throws
    {
        let result = try MergeFixture.merge([
            try MergeFixture.word("generated", "Stellantis Brasil", ["stɛˌlæntɪs bɹəˈzɪl"]),
            try MergeFixture.specific(
                "wikipedia",
                "Stellantis Group",
                .organization,
                ["stɛˈlæntɪs ˈɡɹup"],
                context: "Stellantis Group"
            ),
            try MergeFixture.word("cmudict", "group", ["ɡɹup"]),
            try MergeFixture.word("cmudict", "brasil", ["bɹəˈzɪl"]),
        ])
        let entry = try #require(MergeFixture.entry(result, "Stellantis", .organization))
        #expect(entry.context.isEmpty)
        #expect(entry.detail == "part of Stellantis Group")
        #expect(entry.pronunciations.map(\.ipa) == ["stɛˈlæntɪs"])
        #expect(entry.pronunciations.first?.sources.map(\.rawValue) == ["wikipedia", "generated"])
    }

    @Test
    internal func `D-401 short words, unmatched counts, and words without a stress are left`()
        throws
    {
        let result = try MergeFixture.merge([
            // *vo* has two letters, and *Q9* a digit.
            try MergeFixture.name("generated", "Zorbel vo Q9x", ["ˈzɔɹbəl ˈvoʊ ˈkjunaɪn"]),
            // Two words said as one: nothing can be cut.
            try MergeFixture.word("generated", "Ferdi Nand", ["ˈfɝdənænd"]),
        ])
        let made = result.entries.map(\.entry.spelling).filter { !$0.contains(" ") }
        #expect(made == ["Zorbel"])
    }

    @Test
    internal func `D-423 a word step 3 builds from a source's entry is not cut out (women's)`()
        throws
    {
        let conference = try MergeFixture.name(
            "generated", "Women's Ordination", ["ˈwɪmɪnz ˌɔɹdɪˈneɪʃən"])
        let result = try MergeFixture.merge([
            conference, try MergeFixture.word("cmudict", "women", ["ˈwɪmɪn"]),
            // REQ-MRG-11 leaves it out, and nothing may bring it back.
            try MergeFixture.word("cmudict", "women's", ["ˈwɪmɪnz"]),
        ])
        #expect(!result.searchKeys.contains { $0.key == "womens" })
        #expect(result.possessivesLeftOut == 1)
        // A base only the AI answers give is not enough.
        let weak = try MergeFixture.merge([
            conference, try MergeFixture.word("generated", "women", ["ˈwɪmɪn"]),
        ])
        #expect(weak.searchKeys.contains { $0.key == "womens" })
    }

    @Test
    internal func `D-423 a word takes the kind and the series its longer name ends with`() throws {
        let result = try CategoryFixture.merge(
            [
                try MergeFixture.name(
                    "generated", "Dolores Umbridge", ["dəˈlɔɹɪs ˈʌmbɹɪdʒ"]),
                try MergeFixture.name("cmudict", "Dolores", ["dəˈlɔɹɪs"]),
            ],
            CategoryFixture.Given(
                spellings: [
                    SpellingCategories(
                        key: "dolores umbridge",
                        spelling: "Dolores Umbridge",
                        meanings: [
                            CategoryFixture.fiction("dəˈlɔɹɪs ˈʌmbɹɪdʒ", series: "Harry Potter")
                        ]
                    )
                ],
                evidence: {
                    var evidence = CategoryEvidence()
                    evidence.fictionAnswers = [ExactText("dolores umbridge")]
                    return evidence
                }()
            )
        )
        let umbridge = try #require(MergeFixture.entry(result, "Umbridge", .fiction))
        #expect(umbridge.context == "Harry Potter")
        #expect(umbridge.detail == "part of Dolores Umbridge")
    }

    @Test
    internal func `D-401 a fictional name's word keeps its series`() throws {
        let result = try MergeFixture.merge([
            try MergeFixture.specific(
                "generated", "Ahsoka Tano", .fiction, ["əˈsoʊkə ˈtɑnoʊ"], context: "Star Wars")
        ])
        let entry = try #require(MergeFixture.entry(result, "Ahsoka", .fiction))
        #expect(entry.context == "Star Wars")
        // D-395: the series is no search key.
        #expect(!result.searchKeys.contains { $0.key == "starwars" })
    }
}
