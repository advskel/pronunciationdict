import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of deciding word or name for sources without capitals (REQ-IMP-5, D-108, D-114, D-201,
/// D-223, D-225).
internal struct WordOrNameTests {
    /// Name lists with these surnames, ranked in order, and no given names.
    ///
    /// - Parameter surnames: The surnames, in capitals.
    /// - Returns: The lists.
    private static func names(_ surnames: [String]) -> NameLists {
        NameLists(surnames: MergeFixture.ranked(surnames), givenNames: [])
    }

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
        // D-225: CMUdict's ˈpoʊləs, which no case-aware record gives, joins both entries.
        #expect(name.pronunciations.map(\.ipa) == ["ˈpoʊlɪʃ", "ˈpoʊləs"])
        #expect(name.pronunciations[1].sources.map(\.rawValue) == ["cmudict"])
    }

    @Test
    internal func `D-225 a pronunciation no case-aware record gives joins the word and the name`()
        throws
    {
        let records = [
            try MergeFixture.word("misaki_gold", "rivers", ["ˈɹɪvɚz"]),
            try MergeFixture.name("moby", "Rivers", ["ˈɹɪvɚz"]),
            try MergeFixture.word("cmudict", "rivers", ["ˈɹɪvɚz", "ˈɹaɪvɚz"]),
            // Only a word, and only a name: nothing to join twice.
            try MergeFixture.word("misaki_gold", "zebra", ["ˈzibɹə"]),
            try MergeFixture.word("cmudict", "zebra", ["ˈzɛbɹə"]),
            try MergeFixture.name("moby", "Koch", ["kɑtʃ"]),
            try MergeFixture.word("cmudict", "koch", ["koʊk"]),
        ]
        for order in [records, records.reversed()] {
            let result = try MergeFixture.merge(order)
            let ipa = { (spelling: String, kind: EntryKind) in
                MergeFixture.entry(result, spelling, kind)?.pronunciations.map(\.ipa)
            }
            #expect(ipa("rivers", .word) == ["ˈɹɪvɚz", "ˈɹaɪvɚz"])
            #expect(ipa("Rivers", .name) == ["ˈɹɪvɚz", "ˈɹaɪvɚz"])
            #expect(ipa("zebra", .word) == ["ˈzibɹə", "ˈzɛbɹə"])
            #expect(ipa("Koch", .name) == ["koʊk", "kɑtʃ"])
            #expect(result.entries.count == 4)
        }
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
    internal func `D-225 AmEPD's name mark counts as a case-aware name record`() throws {
        let result = try MergeFixture.merge([
            // Cleese is in no name list: AmEPD's mark alone makes CMUdict's row a name.
            try MergeFixture.name("amepd", "cleese", ["kliz"]),
            try MergeFixture.word("cmudict", "cleese", ["kliz", "klis"]),
            try MergeFixture.name("amepd", "peabody", ["ˈpiˌbɑdi"]),
            try MergeFixture.word("misaki_gold", "peabody", ["ˈpibədi"]),
            try MergeFixture.word("cmudict", "peabody", ["ˈpiˌbɑdi", "ˈpibədi", "ˈpeɪbɑdi"]),
        ])
        #expect(MergeFixture.entry(result, "cleese", .word) == nil)
        let cleese = try #require(MergeFixture.entry(result, "Cleese", .name))
        #expect(cleese.pronunciations.map(\.ipa) == ["kliz", "klis"])
        #expect(cleese.pronunciations[0].sources.map(\.rawValue) == ["amepd", "cmudict"])
        let name = try #require(MergeFixture.entry(result, "Peabody", .name))
        #expect(name.pronunciations[0].sources.map(\.rawValue) == ["amepd", "cmudict"])
        #expect(name.detail == "surname")
        // The one neither has joins both (D-225).
        #expect(name.pronunciations.map(\.ipa) == ["ˈpiˌbɑdi", "ˈpeɪbɑdi"])
        let word = try #require(MergeFixture.entry(result, "peabody", .word))
        #expect(word.pronunciations.map(\.ipa) == ["ˈpibədi", "ˈpeɪbɑdi"])
    }

    @Test
    internal func `D-201 a Wiktionary word with only a foreign pronunciation is no evidence`()
        throws
    {
        // Wiktionary has the German mann in small letters, beside the surname Mann.
        let records = [
            try MergeFixture.borrowed("wiktionary", "mann", .word, [], original: ("de", "man")),
            try MergeFixture.name("moby", "Mann", ["mæn"]),
            try MergeFixture.word("cmudict", "mann", ["mæn", "mɑn"]),
        ]
        for order in [records, records.reversed()] {
            let merger = Merger(names: Self.names(["MANN"]), wordRanks: [:])
            let result = try merger.merge(order)
            // No word mann: CMUdict's second pronunciation is the name's, and the German
            // original, alone in its entry, is left out (D-150).
            #expect(result.entries.map(\.entry.kind) == [.name])
            let name = try #require(MergeFixture.entry(result, "Mann", .name))
            #expect(name.pronunciations.map(\.ipa) == ["mæn", "mɑn"])
            #expect(result.originalsLeftOut == 1)
        }
        // A Wiktionary word with an American pronunciation is evidence as before.
        let spoken = try Merger(names: Self.names(["MANN"]), wordRanks: [:]).merge([
            try MergeFixture.borrowed(
                "wiktionary", "mann", .word, ["mɑn"], original: ("de", "man")),
            try MergeFixture.name("moby", "Mann", ["mæn"]),
            try MergeFixture.word("cmudict", "mann", ["mæn", "mɑn"]),
        ])
        #expect(
            MergeFixture.entry(spoken, "mann", .word)?.pronunciations.map(\.ipa) == ["mɑn", "man"])
        #expect(MergeFixture.entry(spoken, "Mann", .name)?.pronunciations.map(\.ipa) == ["mæn"])
    }

    @Test
    internal func `D-201 a Wiktionary name with only a foreign pronunciation still is evidence`()
        throws
    {
        // Derrida is in no name list; Wiktionary gives it as a surname, with the French only.
        let merger = Merger(
            names: MergeFixture.names, wordRanks: [:], personalNames: ["Derrida"])
        let result = try merger.merge([
            try MergeFixture.borrowed(
                "wiktionary", "Derrida", .name, [], original: ("fr", "dɛ.ʁi.da")),
            try MergeFixture.word("cmudict", "derrida", ["dɛˈɹidə"]),
        ])
        #expect(result.entries.map(\.entry.kind) == [.name])
        let name = try #require(MergeFixture.entry(result, "Derrida", .name))
        #expect(name.pronunciations.map(\.ipa) == ["dɛˈɹidə", "dɛ.ʁi.da"])
        #expect(name.pronunciations.map(\.label) == [.american, .original])
        #expect(result.originalsLeftOut == 0)
    }

    @Test
    internal func `D-223 a Wiktionary proper noun in capitals only is a word`() throws {
        // The Census has CIA as a surname, and Wiktionary gives NATO among its surnames: neither
        // confirms a spelling in capitals only, as D-102 never makes Misaki gold's a name.
        let merger = Merger(
            names: Self.names(["CIA", "PEABODY", "X"]),
            wordRanks: [:],
            personalNames: ["NATO", "Pynchon"]
        )
        let result = try merger.merge([
            try MergeFixture.name("wiktionary", "CIA", ["ˌsiˌaɪˈeɪ"]),
            try MergeFixture.name("wiktionary", "NATO", ["ˈneɪtoʊ"]),
            try MergeFixture.name("wiktionary", "X", ["ɛks"]),
            try MergeFixture.name("wiktionary", "Peabody", ["ˈpibədi"]),
            try MergeFixture.name("wiktionary", "Pynchon", ["ˈpɪntʃən"]),
            // CMUdict's row follows: with no name entry, the Census alone would make it a name.
            try MergeFixture.word("cmudict", "cia", ["ˌsiˌaɪˈeɪ"]),
        ])
        #expect(
            result.entries.map { "\($0.entry.spelling) \($0.entry.kind.code)" } == [
                "CIA word", "NATO word", "X word", "Peabody name", "Pynchon name",
            ])
        let cia = try #require(MergeFixture.entry(result, "CIA", .word))
        #expect(cia.pronunciations.first?.sources.map(\.rawValue) == ["wiktionary", "cmudict"])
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
