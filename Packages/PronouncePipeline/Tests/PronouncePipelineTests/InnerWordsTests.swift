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
    internal func `REQ-MRG-12 D-525 a well-known person of the AI gives no word but is listed`()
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
        #expect(result.searchKeys.first { $0.key == "akhsarbekabaev" }?.isListed == true)
        #expect(MergeFixture.entry(result, "Orlovac", .name) != nil)
        #expect(result.searchKeys.first { $0.key == "benediktorlovac" }?.isListed == true)
    }

    @Test
    internal func `REQ-MRG-12 D-526 a person with the letters of an inner word does not hide it`()
        throws
    {
        var merger = Merger(names: MergeFixture.names, wordRanks: [:])
        merger.evidence.knownPeople = [ExactText("wu jing")]
        let result = try merger.merge([
            try MergeFixture.specific(
                "generated", "Wu Jing", .person, ["ˌwu ˈdʒɪŋ"], context: "Wu Jing"),
            try MergeFixture.specific(
                "generated", "Sha Wujing", .fiction, ["ˌʃɑ wuˈdʒɪŋ"], context: "Journey"),
        ])
        let word = try #require(MergeFixture.entry(result, "Wujing", .fiction))
        #expect(word.detail == "part of Sha Wujing")
        #expect(MergeFixture.entry(result, "Wu Jing", .person) != nil)
    }

    @Test
    internal func `D-526 a person of an entry's very spelling changes nothing of it or its words`()
        throws
    {
        var merger = Merger(names: MergeFixture.names, wordRanks: [:])
        merger.evidence.knownPeople = [ExactText("hanaya yohei")]
        merger.evidence.lists = [
            ExactText("hanaya yohei"): ListCategory(kind: .brand, detail: "restaurants")
        ]
        let brand = try MergeFixture.word("generated", "Hanaya Yohei", ["hɑˈnɑjə ˈjoʊheɪ"])
        let person = try MergeFixture.specific(
            "generated", "Hanaya Yohei", .person, ["ˌhɑnɑjə ˈjoʊheɪ"], context: "Hanaya Yohei")
        let alone = try merger.merge([brand]).entries.map(\.entry)
        let together = try merger.merge([brand, person]).entries.map(\.entry)
        #expect(Set(together.filter { $0.kind != .person }) == Set(alone))
        #expect(together.count == alone.count + 1)
    }

    @Test
    internal func `REQ-REV-12 D-526 the review sees a spelling without a person of its letters`()
        throws
    {
        var merger = Merger(names: MergeFixture.names, wordRanks: [:])
        merger.evidence.knownPeople = [ExactText("song jiang")]
        let place = try MergeFixture.name("generated", "Songjiang", ["ˌsʊŋˈdʒjɑŋ"])
        let person = try MergeFixture.specific(
            "generated", "Song Jiang", .person, ["ˌsʊŋ ˈdʒjɑŋ"], context: "Song Jiang")
        let alone = try merger.merge([place]).spellings
        let together = try merger.merge([place, person]).spellings
        #expect(!alone.sayLines.isEmpty)
        #expect(together.sayLines.map(\.question) == alone.sayLines.map(\.question))
        #expect(together.orderLines.isEmpty)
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
