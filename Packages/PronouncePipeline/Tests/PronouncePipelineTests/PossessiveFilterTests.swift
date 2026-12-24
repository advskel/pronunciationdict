import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of the possessives the merge leaves out (REQ-MRG-11, D-400).
internal struct PossessiveFilterTests {
    @Test
    internal func `D-400 a possessive the key or step 3 answers is left out`() throws {
        let result = try MergeFixture.merge([
            try MergeFixture.word("wiktionary", "Massachusetts", ["ˌmæsəˈtʃusəts"]),
            try MergeFixture.word("cmudict", "massachusetts'", ["ˌmæsəˈtʃusəts"]),
            // No other entry has the key: step 3 builds it from *abbott*.
            try MergeFixture.word("cmudict", "abbott", ["ˈæbət"]),
            try MergeFixture.word("cmudict", "abbott's", ["ˈæbəts"]),
            // The key's own entry is the plural.
            try MergeFixture.word("cmudict", "mother", ["ˈmʌðɚ"]),
            try MergeFixture.word("cmudict", "mothers", ["ˈmʌðɚz"]),
            try MergeFixture.word("cmudict", "mother's", ["ˈmʌðɚz"]),
            // The extra syllable of a possessive in s'.
            try MergeFixture.word("cmudict", "james", ["dʒeɪmz"]),
            try MergeFixture.word("cmudict", "james'", ["ˈdʒeɪmzɪz"]),
        ])
        let spellings = result.entries.map(\.entry.spelling).sorted()
        #expect(spellings == ["Massachusetts", "abbott", "james", "mother", "mothers"])
        #expect(result.possessivesLeftOut == 4)
    }

    @Test
    internal func `D-410 a possessive that is a brand's name stays, as that brand`() throws {
        var given = CategoryFixture.Given()
        given.evidence.possessiveBrands = [
            ExactText("wendy's"): BrandFact(
                name: "Wendy's",
                category: ListCategory(kind: .brand, detail: "American fast food chain"))
        ]
        let result = try CategoryFixture.merge(
            [
                try MergeFixture.name("cmudict", "Wendy", ["ˈwɛndi"]),
                try MergeFixture.word("cmudict", "wendy's", ["ˈwɛndiz"]),
                try MergeFixture.word("cmudict", "abbott", ["ˈæbət"]),
                try MergeFixture.word("cmudict", "abbott's", ["ˈæbəts"]),
            ],
            given
        )
        #expect(
            CategoryFixture.lines(result) == [
                "abbott: word", "Wendy: name", "Wendy's: brand, American fast food chain",
            ])
        #expect(result.possessivesLeftOut == 1)
        // REQ-CAT-3: the list decides it, so nobody is asked.
        #expect(!result.questions.contains { $0.key == "wendy's" })
    }

    @Test
    internal func `D-423 a possessive stays while another entry spelled so is shown first`()
        throws
    {
        let rangers = try MergeFixture.specific(
            "wikipedia",
            "Queen's",
            .organization,
            ["ˈkwaɪɹæŋ"],
            context: "Queen's York Rangers"
        )
        let records = [
            try MergeFixture.word("cmudict", "queen", ["kwin"]),
            try MergeFixture.word("cmudict", "queens", ["kwinz"]),
            try MergeFixture.word("cmudict", "queen's", ["kwinz"]),
        ]
        #expect(try MergeFixture.merge(records).possessivesLeftOut == 1)
        // The lookup shows *Queen's* first for "queen's", and it is said otherwise.
        #expect(try MergeFixture.merge(records + [rangers]).possessivesLeftOut == 0)
    }

    @Test
    internal func `REQ-MRG-11 beside other words only a possessive that is another word stays`()
        throws
    {
        let result = try MergeFixture.merge([
            // *Karen's* is said as the name is, and *Karens* and the word *karen* otherwise.
            try MergeFixture.word("misaki_silver", "karen", ["kəˈɹɛn"]),
            try MergeFixture.name("cmudict", "Karen", ["ˈkɛɹən"]),
            try MergeFixture.name("cmudict", "Karen's", ["ˈkɛɹənz"]),
            try MergeFixture.word("misaki_gold", "Karens", ["kəˈɹɛnz"]),
            // A slip, and one that repeats the plural's second sound.
            try MergeFixture.word("cmudict", "month", ["mʌnθ"]),
            try MergeFixture.word("cmudict", "months", ["mʌnθs"]),
            try MergeFixture.word("cmudict", "months'", ["mɑnθs"]),
            try MergeFixture.word("cmudict", "object", ["əbˈdʒɛkt", "ˈɑbdʒɛkt"]),
            try MergeFixture.word("cmudict", "objects", ["əbˈdʒɛkts", "ˈɑbdʒɛkts"]),
            try MergeFixture.word("cmudict", "object's", ["ˈɑbdʒɛkts"]),
            // A plural's own, however it is said, and one that differs in a weak vowel.
            try MergeFixture.word("cmudict", "property", ["ˈpɹɑpɚti"]),
            try MergeFixture.word("cmudict", "properties", ["ˈpɹɑpɚtiz"]),
            try MergeFixture.word("cmudict", "properties'", ["ˈpɹoʊpɚtiz"]),
            try MergeFixture.word("cmudict", "volumes", ["ˈvɑljumz"]),
            try MergeFixture.word("cmudict", "volume's", ["ˈvɑljəmz"]),
            // The place's own, in CMUdict's small letters.
            try MergeFixture.name("wiktionary", "Illinois", ["ˌɪləˈnɔɪz"]),
            try MergeFixture.word("cmudict", "illinois'", ["ˈɪlɪnɔɪz"]),
            // Neither a place nor a word with a capital is the word, though said so second.
            try MergeFixture.word("wiktionary", "Tours", ["tʊɹ", "tʊɹz"]),
            try MergeFixture.word("cmudict", "tour", ["tʊɹ"]),
            try MergeFixture.word("cmudict", "tour's", ["tʊɹz"]),
            try MergeFixture.specific(
                "wikipedia", "Tours", .place, ["tʊɹ", "tʊɹz"], context: "Tours, France"),
            // No base tells that this one is wrong.
            try MergeFixture.name("cmudict", "Zabars", ["ˈzɑbɑɹs"]),
            try MergeFixture.word("cmudict", "zabar's", ["ˈzeɪbɑɹz"]),
        ])
        let kept = result.entries.map(\.entry.spelling).filter { $0.contains("'") }
        #expect(kept.sorted() == ["Karen's", "tour's", "zabar's"])
        #expect(result.possessivesLeftOut == 5)
    }

    @Test
    internal func `REQ-MRG-11 a base that only the AI gives does not tell that one is wrong`()
        throws
    {
        // The lookup passes such a base over (D-353), so *zorp's* is as unknown as without it.
        let records = [
            try MergeFixture.word("cmudict", "zorps", ["ˈzɑɹəps"]),
            try MergeFixture.word("cmudict", "zorp's", ["zoʊps"]),
        ]
        let generated = try MergeFixture.word("generated", "zorp", ["zæp"])
        #expect(try MergeFixture.merge(records + [generated]).possessivesLeftOut == 0)
        let sourced = try MergeFixture.word("moby", "zorp", ["zæp"])
        #expect(try MergeFixture.merge(records + [sourced]).possessivesLeftOut == 1)
    }

    @Test
    internal func `D-400 contractions, names with a capital, and other sounds stay`() throws {
        let result = try MergeFixture.merge([
            // P-MRG-1: *it's* is "it is", though *its* sounds the same.
            try MergeFixture.word("cmudict", "its", ["ɪts"]),
            try MergeFixture.word("cmudict", "it's", ["ɪts"]),
            try MergeFixture.word("wiktionary", "McDonald's", ["məkˈdɑnəldz"]),
            try MergeFixture.word("cmudict", "mcdonald", ["məkˈdɑnəld"]),
            // No base, and a sound the base does not give.
            try MergeFixture.word("cmudict", "zabar's", ["ˈzeɪbɑɹz"]),
            try MergeFixture.word("cmudict", "invesco", ["ɪnˈvɛskoʊ"]),
            try MergeFixture.word("cmudict", "invesco's", ["ɪnˈvɛsoʊz"]),
            // The override list is never left out.
            try MergeFixture.word("cmudict", "lloyd", ["lɔɪd"]),
            try MergeFixture.word("override", "lloyd's", ["lɔɪdz"]),
            // A base only the AI answers give may be passed over by the lookup (D-353).
            try MergeFixture.word("generated", "zyzz", ["zɪz"]),
            try MergeFixture.word("cmudict", "zyzz's", ["ˈzɪzɪz"]),
            // A clipped word is no possessive.
            try MergeFixture.word("cmudict", "runnin'", ["ˈɹʌnɪn"]),
        ])
        #expect(result.possessivesLeftOut == 0)
        #expect(result.entries.count == 12)
    }
}
