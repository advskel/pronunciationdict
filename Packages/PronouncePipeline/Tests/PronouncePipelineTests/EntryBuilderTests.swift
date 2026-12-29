import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of the labels, the detail, and the spelling the merge gives an entry (REQ-MRG-4,
/// REQ-MRG-8, D-111, D-114, D-136, D-224).
internal struct EntryBuilderTests {
    /// A record of Peabody, Massachusetts with a detail.
    ///
    /// - Parameters:
    ///   - source: The source's code.
    ///   - detail: The detail.
    /// - Returns: The record with its source.
    /// - Throws: `RecordError` for a record that breaks a rule.
    private static func peabody(_ source: String, detail: String) throws -> SourcedRecord {
        MergeFixture.make(
            source,
            try Record(
                spelling: "Peabody",
                kind: .place,
                pronunciations: [RecordPronunciation(ipa: "ˈpibədi")],
                context: "Peabody, Massachusetts",
                detail: detail
            )
        )
    }

    @Test
    internal func `REQ-MRG-8 the detail comes from the highest-ranked source that has one (R1-52)`()
        throws
    {
        // VOA's detail is first in code-point order, and Wikipedia's source is ranked higher.
        let records = [
            try Self.peabody("voa", detail: "a region"),
            try Self.peabody("wikipedia", detail: "city in Essex County"),
            try MergeFixture.specific(
                "override", "Peabody", .place, ["ˈpibədi"], context: "Peabody, Massachusetts"),
        ]
        for order in [records, records.reversed()] {
            let result = try MergeFixture.merge(order)
            #expect(result.entries.map(\.entry.detail) == ["city in Essex County"])
        }
    }

    @Test
    internal func `REQ-MRG-8 two details from one source: the first by code point (R1-46)`()
        throws
    {
        let records = [
            try Self.peabody("wikipedia", detail: "town"),
            try Self.peabody("wikipedia", detail: "city in Essex County"),
            try Self.peabody("wikipedia", detail: "Town"),
        ]
        for order in [records, records.reversed()] {
            let result = try MergeFixture.merge(order)
            #expect(result.entries.map(\.entry.detail) == ["Town"])
        }
    }

    @Test
    internal func `REQ-MRG-4 labels from sources, AI answers, and the rest`() throws {
        let result = try MergeFixture.merge([
            try MergeFixture.labeled(
                try MergeFixture.specific(
                    "wikipedia", "Peabody", .place, ["ˈpibədi"], context: "Peabody, Massachusetts"),
                .local),
            try MergeFixture.specific(
                "voa", "Peabody", .place, ["ˈpibɑdi", "ˈpeɪbɑdi"], context: "Peabody, Massachusetts"
            ),
            try MergeFixture.word("generated", "zorbly", ["ˈzɔɹbli"]),
            try MergeFixture.word("generated", "flarn", ["flɑɹn"]),
            try MergeFixture.word("cmudict", "flarn", ["flɑɹn"]),
        ])
        let place = try #require(MergeFixture.entry(result, "Peabody", .place))
        #expect(place.pronunciations.map(\.label) == [.local, .common, .also])
        let zorbly = try #require(MergeFixture.entry(result, "zorbly", .word))
        #expect(zorbly.pronunciations[0].label == .aiAnswer)
        #expect(MergeFixture.entry(result, "flarn", .word)?.pronunciations[0].label == .common)
    }

    @Test
    internal func `D-320 the AI answers' labels are not kept`() throws {
        let place = try MergeFixture.specific(
            "generated", "Raynham", .place, ["ˈɹeɪnəm"], context: "Raynham, Massachusetts")
        let gnocchi = try MergeFixture.borrowed(
            "generated", "gnoki", .word, ["ˈnoʊki"], original: (language: "it", ipa: "ˈɲɔk.ki"))
        let result = try MergeFixture.merge([
            try MergeFixture.labeled(place, .local),
            gnocchi,
            try MergeFixture.labeled(try MergeFixture.word("generated", "flarn", ["flɑɹn"]), .own),
            try MergeFixture.word("cmudict", "flarn", ["flɑɹn"]),
        ])
        // A `local` from the generator alone is `ai`.
        let raynham = try #require(MergeFixture.entry(result, "Raynham", .place))
        #expect(raynham.pronunciations.map(\.label) == [.aiAnswer])
        #expect(raynham.pronunciations.map(\.reviewed) == [false])
        // A generated original is `original`, not reviewed, so the card flags it.
        let word = try #require(MergeFixture.entry(result, "gnoki", .word))
        #expect(word.pronunciations.map(\.label) == [.aiAnswer, .original])
        #expect(word.pronunciations.map(\.reviewed) == [false, false])
        // Beside another source, the label comes from the others (REQ-MRG-4).
        let flarn = try #require(MergeFixture.entry(result, "flarn", .word))
        #expect(flarn.pronunciations.map(\.label) == [.common])
        #expect(flarn.pronunciations.map(\.reviewed) == [true])
    }

    @Test
    internal func `D-111 common goes to the first pronunciation without a label`() throws {
        let result = try MergeFixture.merge([
            try MergeFixture.labeled(
                try MergeFixture.specific("override", "Saoirse", .name, ["ˈsɪɹʃə"], context: ""),
                .own),
            try MergeFixture.name("misaki_gold", "Saoirse", ["ˈsɔɹʃə"]),
        ])
        let name = try #require(MergeFixture.entry(result, "Saoirse", .name))
        #expect(name.pronunciations.map(\.label) == [.own, .common])
    }

    @Test
    internal func `D-114 of two labels sources set, the higher-ranked source's is kept`() throws {
        let sayHow = try MergeFixture.specific(
            "sayhow", "Ed Koch", .person, ["ɛd ˈkɑtʃ"], context: "Ed Koch")
        let wikipedia = try MergeFixture.specific(
            "wikipedia", "Ed Koch", .person, ["ɛd ˈkɑtʃ"], context: "Ed Koch")
        let result = try MergeFixture.merge([
            try MergeFixture.labeled(sayHow, .own), try MergeFixture.labeled(wikipedia, .local),
        ])
        let person = try #require(MergeFixture.entry(result, "Ed Koch", .person))
        #expect(person.pronunciations.map(\.label) == [.local])
    }

    @Test
    internal func `D-224 a name is spelled with a capital first`() throws {
        let names = NameLists(
            surnames: MergeFixture.ranked(["ELISA", "MOON", "DEKLERK", "MACDONALD"]),
            givenNames: [])
        let records = [
            // Wiktionary, the better source, writes eLISA; Moby's Elisa starts with a capital.
            try MergeFixture.name("wiktionary", "eLISA", ["ɪˈlaɪzə"]),
            try MergeFixture.name("moby", "Elisa", ["ɪˈlaɪzə"]),
            // No source starts these with a capital, so the first letter is made one.
            try MergeFixture.name("wikipedia", "moon", ["mun"]),
            try MergeFixture.name("wiktionary", "de Klerk", ["dəˈklɛɹk"]),
            // Of the spellings that start with a capital, the fewest capitals, from any source.
            try MergeFixture.name("wiktionary", "MacDonald", ["məkˈdɑnəld"]),
            try MergeFixture.name("moby", "MacDonald", ["məkˈdɑnəld"]),
            try MergeFixture.name("moby", "Macdonald", ["məkˈdɑnəld"]),
        ]
        for order in [records, records.reversed()] {
            let result = try Merger(names: names, wordRanks: [:]).merge(order)
            #expect(
                result.entries.map(\.entry.spelling) == ["De Klerk", "Elisa", "Macdonald", "Moon"])
            #expect(result.entries.allSatisfy { $0.entry.kind == .name })
        }
        // A word keeps its source's spelling (REQ-MRG-8).
        let word = try MergeFixture.merge([try MergeFixture.word("wiktionary", "eBay", ["ˈiˌbeɪ"])])
        #expect(word.entries.map(\.entry.spelling) == ["eBay"])
    }

    @Test
    internal func `REQ-MRG-8 a name loses an accent that people do not write (D-455)`() throws {
        var names = NameLists(surnames: [], givenNames: [])
        names.commonSpellings = CommonSpellings(
            words: ["Chang", "jose", "jesus", "pate", "José"], rarities: [])
        let result = try Merger(names: names, wordRanks: [:]).merge([
            try MergeFixture.name("wikipedia", "Cháng", ["tʃæŋ"]),
            // Written both ways, and by nobody without the accent.
            try MergeFixture.name("wikipedia", "José", ["hoʊˈzeɪ"]),
            try MergeFixture.name("wikipedia", "Siân", ["ʃɑn"]),
            // The accent sets it apart from the plain name (REQ-MRG-1).
            try MergeFixture.name("wikipedia", "Jesus", ["ˈdʒizəs"]),
            try MergeFixture.name("wikipedia", "Jesús", ["heɪˈsus"]),
            // A word keeps its source's spelling.
            try MergeFixture.word("wiktionary", "pâté", ["pæˈteɪ"]),
        ])
        #expect(
            Set(result.entries.map(\.entry.spelling))
                == ["Chang", "José", "Siân", "Jesus", "Jesús", "pâté"])
    }

    @Test
    internal func `P-MRG-3 a plain spelling counts among the 50,000 most frequent words`() {
        let words = (0..<49_999).map { "word\($0)" }
        #expect(
            CommonSpellings(words: words + ["chang"], rarities: []).plainForm(of: "Cháng")
                == "Chang")
        #expect(
            CommonSpellings(words: words + ["x", "chang"], rarities: []).plainForm(of: "Cháng")
                == nil)
        // The accented form counts wherever it stands.
        let both = CommonSpellings(words: ["chang"] + words + ["x", "cháng"], rarities: [])
        #expect(both.plainForm(of: "Cháng") == nil)
        #expect(CommonSpellings.empty.plainForm(of: "Cháng") == nil)
        #expect(CommonSpellings(words: ["chang"], rarities: []).plainForm(of: "Chang") == nil)
    }

    @Test
    internal func `REQ-MRG-8 D-505 of two spellings, the one of the word's own language`() throws {
        let danish = try #require(LanguageTag("da"))
        let original = RecordPronunciation(
            ipa: "smœrəbrøːˀð",
            language: danish,
            label: .original,
            written: NativeSpelling("smørrebrød")
        )
        let answer = try MergeFixture.word("generated", "smorrebrod", ["ˈsmɔɹəˌbɹɑd"])
        let spelled = { (spellings: [String]) in
            let records = try spellings.map { spelling in
                MergeFixture.make(
                    "wiktionary",
                    try Record(spelling: spelling, kind: .word, pronunciations: [original]))
            }
            return try MergeFixture.merge(records + [answer]).entries.map(\.entry.spelling)
        }
        #expect(try spelled(["smörrebröd", "smørrebrød"]) == ["smørrebrød"])
        #expect(try spelled(["smørrebrød", "smörrebröd"]) == ["smørrebrød"])
        // A plain spelling among them stays.
        #expect(try spelled(["smørrebrød", "smorrebrod"]) == ["smorrebrod"])
    }
}
