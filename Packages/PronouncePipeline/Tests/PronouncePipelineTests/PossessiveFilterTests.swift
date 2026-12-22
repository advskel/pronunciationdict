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
