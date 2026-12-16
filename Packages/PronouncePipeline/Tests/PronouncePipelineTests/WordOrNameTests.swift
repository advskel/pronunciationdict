import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of deciding word or name for sources without capitals (REQ-IMP-5, D-108, D-114).
internal struct WordOrNameTests {
    @Test
    internal func `REQ-IMP-5 polish and Polish each keep their own pronunciation`() throws {
        let result = try MergeFixture.merge([
            try MergeFixture.word("misaki_gold", "polish", ["ˈpɑlɪʃ"]),
            try MergeFixture.name("misaki_gold", "Polish", ["ˈpoʊlɪʃ"]),
            try MergeFixture.word(
                "cmudict", "polish", ["ˈpɑlɪʃ", "ˈpoʊlɪʃ", "ˈpɑləʃ", "ˈpoʊləs"]),
        ])
        let word = try #require(MergeFixture.entry(result, "polish", .word))
        #expect(word.pronunciations.map(\.ipa) == ["ˈpɑlɪʃ", "ˈpoʊləs"])
        #expect(word.pronunciations[0].sources.map(\.rawValue) == ["misaki_gold", "cmudict"])
        let name = try #require(MergeFixture.entry(result, "Polish", .name))
        #expect(name.pronunciations.map(\.ipa) == ["ˈpoʊlɪʃ"])
    }

    @Test
    internal func `REQ-IMP-5 a name when case-aware sources have only the name`() throws {
        // Abel is in neither name list, so the name must come from a case-aware source; Misaki
        // gold's would count only if a list had it (D-131), and Wiktionary's because Wiktionary
        // gives it as a given name (D-144).
        let merger = Merger(names: MergeFixture.names, wordRanks: [:], personalNames: ["Abel"])
        let result = try merger.merge([
            try MergeFixture.name("wiktionary", "Abel", ["ˈeɪbəl"]),
            try MergeFixture.word("misaki_silver", "abel", ["ˈeɪbəl"]),
            try MergeFixture.word("misaki_gold", "rivers", ["ˈɹɪvɚz"]),
            try MergeFixture.word("cmudict", "rivers", ["ˈɹɪvɚz"]),
            try MergeFixture.word("cmudict", "mary", ["ˈmɛɹi"]),
        ])
        #expect(result.entries.map(\.entry.spelling) == ["rivers", "Abel", "Mary"])
        #expect(MergeFixture.entry(result, "Mary", .name)?.detail == "given name")
    }

    @Test
    internal func `D-114 AmEPD's name marks decide only AmEPD's rows`() throws {
        let result = try MergeFixture.merge([
            try MergeFixture.name("amepd", "cleese", ["kliz"]),
            try MergeFixture.word("cmudict", "cleese", ["kliz"]),
            try MergeFixture.name("amepd", "peabody", ["ˈpiˌbɑdi"]),
            try MergeFixture.word("misaki_gold", "peabody", ["ˈpibədi"]),
            try MergeFixture.word("cmudict", "peabody", ["ˈpiˌbɑdi", "ˈpibədi", "ˈpeɪbɑdi"]),
        ])
        #expect(MergeFixture.entry(result, "cleese", .word) != nil)
        #expect(MergeFixture.entry(result, "Cleese", .name) != nil)
        let name = try #require(MergeFixture.entry(result, "Peabody", .name))
        #expect(name.pronunciations[0].sources.map(\.rawValue) == ["amepd", "cmudict"])
        #expect(name.detail == "surname")
        let word = try #require(MergeFixture.entry(result, "peabody", .word))
        #expect(word.pronunciations.map(\.ipa) == ["ˈpibədi", "ˈpeɪbɑdi"])
    }

    @Test
    internal func `D-108 a possessive in a name list stays a word`() throws {
        let result = try MergeFixture.merge([try MergeFixture.word("cmudict", "all's", ["ɔlz"])])
        #expect(MergeFixture.entry(result, "all's", .word) != nil)
    }

    @Test
    internal func `D-131 a gold name the lists lack is a word, and CMUdict's row joins it`() throws
    {
        let records = [
            try MergeFixture.name("misaki_gold", "Moscow", ["ˈmɑskoʊ"]),
            try MergeFixture.word("cmudict", "moscow", ["ˈmɑˌskoʊ", "ˈmɑˌskaʊ"]),
            try MergeFixture.word("misaki_silver", "moscow", ["ˈmɔskoʊ"]),
        ]
        for order in [records, records.reversed()] {
            let result = try MergeFixture.merge(order, wordRanks: ["moscow": 1_000])
            // One entry: a word, with gold's capital, and every row's pronunciations.
            #expect(result.entries.map(\.entry.kind) == [.word])
            let word = try #require(MergeFixture.entry(result, "Moscow", .word))
            #expect(word.pronunciations.map(\.ipa) == ["ˈmɑskoʊ", "ˈmɔskoʊ", "ˈmɑˌskaʊ"])
            #expect(word.pronunciations[0].sources.map(\.rawValue) == ["misaki_gold", "cmudict"])
            #expect(word.detail == nil)
            // It takes its popularity from the word frequency list.
            #expect(result.searchKeys.map(\.popularity) == [Popularity.figure(rank: 1_000)])
        }
    }

    @Test
    internal func `D-131 a gold name a list has stays a name`() throws {
        let result = try MergeFixture.merge([
            try MergeFixture.name("misaki_gold", "Jordan", ["ˈdʒɔɹdən"]),
            try MergeFixture.name("misaki_gold", "O'Neal", ["oʊˈnil"]),
            try MergeFixture.word("cmudict", "jordan", ["ˈdʒɔɹdən"]),
            try MergeFixture.word("cmudict", "o'neal", ["oʊˈnil"]),
        ])
        #expect(result.entries.map(\.entry.kind) == [.name, .name])
        #expect(result.entries.map(\.entry.spelling) == ["Jordan", "O'Neal"])
        #expect(result.entries.map(\.entry.detail) == ["surname and given name", "surname"])
        // Only Misaki gold's, Moby's, and Wiktionary's names are checked: another source's
        // name needs no list (D-144, D-180).
        let other = try MergeFixture.merge([
            try MergeFixture.name("wikipedia", "Moscow", ["ˈmɑskoʊ"]),
            try MergeFixture.name("amepd", "moscow", ["ˈmɑskoʊ"]),
        ])
        #expect(other.entries.map(\.entry.kind) == [.name])
    }

    @Test
    internal func `D-131 a twin with another sound shares one word entry, and both are kept`()
        throws
    {
        let records = [
            try MergeFixture.name("misaki_gold", "Mobile", ["moʊˈbil"]),
            try MergeFixture.word("misaki_gold", "mobile", ["ˈmoʊbəl"]),
            try MergeFixture.word("cmudict", "mobile", ["ˈmoʊbəl", "moʊˈbil", "ˈmoʊˌbaɪl"]),
        ]
        for order in [records, records.reversed()] {
            let result = try MergeFixture.merge(order)
            #expect(result.entries.map(\.entry.kind) == [.word])
            // D-106: of gold's two spellings, the one with fewer capitals.
            let word = try #require(MergeFixture.entry(result, "mobile", .word))
            #expect(word.pronunciations.map(\.ipa) == ["moʊˈbil", "ˈmoʊbəl", "ˈmoʊˌbaɪl"])
            #expect(word.pronunciations.map(\.sources.count) == [2, 2, 1])
        }
    }
}
