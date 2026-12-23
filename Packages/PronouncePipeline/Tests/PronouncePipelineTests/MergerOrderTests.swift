import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of the order of an entry's pronunciations (REQ-MRG-3, REQ-MRG-7, D-112, D-417).
internal struct MergerOrderTests {
    @Test
    internal func `D-112 a tie in the best source keeps the first IPA in code-point order`() throws
    {
        let result = try MergeFixture.merge([
            try MergeFixture.word("cmudict", "concluded", ["kənˈkludɪd", "kənˈkludəd"]),
            try MergeFixture.word("cmudict", "to", ["tu", "tɪ", "tə"]),
        ])
        let concluded = try #require(MergeFixture.entry(result, "concluded", .word))
        #expect(concluded.pronunciations.map(\.ipa) == ["kənˈkludəd"])
        #expect(MergeFixture.entry(result, "to", .word)?.pronunciations.map(\.ipa) == ["tu", "tə"])
    }

    @Test
    internal func `REQ-MRG-3 order is best rank, then more families, then IPA text`() throws {
        let result = try MergeFixture.merge([
            try MergeFixture.word("misaki_gold", "either", ["ˈaɪðɚ", "ˈiðɚ"]),
            try MergeFixture.word("cmudict", "either", ["ˈiðɚ", "ˈiðɚz"]),
            try MergeFixture.word("wiktionary", "either", ["ˈiðɚz"]),
            try MergeFixture.word("moby", "either", ["ˈaɪzɚ"]),
        ])
        let either = try #require(MergeFixture.entry(result, "either", .word))
        #expect(either.pronunciations.map(\.ipa) == ["ˈiðɚ", "ˈaɪðɚ", "ˈiðɚz", "ˈaɪzɚ"])
    }

    @Test
    internal func `D-426 of one source's pronunciations, its own order breaks ties (Kenya)`() throws
    {
        let result = try MergeFixture.merge([
            try MergeFixture.specific(
                "wikipedia", "Lakshmi", .myth, ["ˈlʌkʃmi", "ˈlækʃmi", "ˈlɑkʃmi"], context: "Lakshmi"
            ),
            // Two articles, one on the country and one that lists things about it.
            MergeFixture.make(
                "wikipedia",
                try Record(
                    spelling: "Kenya",
                    kind: .place,
                    pronunciations: [RecordPronunciation(ipa: "ˈkɛnjə")],
                    context: "Kenya",
                    detail: nil,
                    reference: "Kenya"
                )),
            MergeFixture.make(
                "wikipedia",
                try Record(
                    spelling: "Kenya",
                    kind: .place,
                    pronunciations: ["ˈkinjə", "ˈkɛnjə"].map { RecordPronunciation(ipa: $0) },
                    context: "Kenya",
                    detail: nil,
                    reference: "Outline of Kenya"
                )),
        ])
        #expect(
            MergeFixture.entry(result, "Lakshmi", .myth)?.pronunciations.map(\.ipa)
                == ["ˈlʌkʃmi", "ˈlækʃmi", "ˈlɑkʃmi"])
        #expect(
            MergeFixture.entry(result, "Kenya", .place)?.pronunciations.map(\.ipa)
                == ["ˈkɛnjə", "ˈkinjə"])
        // CMUdict's first says nothing: its *Grier* begins with a machine's guess.
        let cmudict = try MergeFixture.merge([
            try MergeFixture.word("cmudict", "grier", ["ˈɡɹaɪɚ", "ɡɹɪɹ"])
        ])
        #expect(
            cmudict.entries.first?.entry.pronunciations.map(\.ipa) == ["ɡɹɪɹ", "ˈɡɹaɪɚ"])
    }

    @Test
    internal func `D-417 two dictionaries that agree come before Wikipedia alone (Jose)`() throws {
        let result = try MergeFixture.merge([
            try MergeFixture.name("wikipedia", "Koch", ["koʊtʃ"]),
            try MergeFixture.name("wiktionary", "Koch", ["koʊk"]),
            try MergeFixture.name("cmudict", "Koch", ["koʊk"]),
            try MergeFixture.name("moby", "Koch", ["kɑtʃ"]),
            // The AI answers and one dictionary are not two dictionaries.
            try MergeFixture.name("wikipedia", "Jordan", ["ˈdʒɝdən"]),
            try MergeFixture.name("cmudict", "Jordan", ["ˈdʒɔɹdən"]),
            try MergeFixture.name("generated", "Jordan", ["ˈdʒɔɹdən"]),
            // Of a place with a context, its article tells.
            try MergeFixture.specific(
                "wikipedia", "Lima", .place, ["ˈlaɪmə"], context: "Lima, Ohio"),
            try MergeFixture.specific(
                "voa", "Lima", .place, ["ˈlimə"], context: "Lima, Ohio"),
            try MergeFixture.specific(
                "sayhow", "Lima", .place, ["ˈlimə"], context: "Lima, Ohio"),
        ])
        let sounds = { (spelling: String, kind: EntryKind) in
            MergeFixture.entry(result, spelling, kind)?.pronunciations.map(\.ipa)
        }
        // The one sound of a single dictionary keeps its place after Wikipedia's.
        #expect(sounds("Koch", .name) == ["koʊk", "koʊtʃ", "kɑtʃ"])
        #expect(sounds("Jordan", .name) == ["ˈdʒɝdən", "ˈdʒɔɹdən"])
        #expect(sounds("Lima", .place) == ["ˈlaɪmə", "ˈlimə"])
    }

    @Test
    internal func `REQ-MRG-7 original-language pronunciations come last, labeled original`()
        throws
    {
        let german = try #require(LanguageTag("de"))
        let original = RecordPronunciation(ipa: "ˈaɪ̯nʃpɛnɐ", language: german, label: .original)
        let other = RecordPronunciation(ipa: "ˈaɪnʃpɛnɐ", language: german)
        let record = try Record(
            spelling: "Einspänner",
            kind: .word,
            pronunciations: [RecordPronunciation(ipa: "ˈaɪnˌspɛnɚ"), original, other]
        )
        let result = try MergeFixture.merge([
            SourcedRecord(source: SourceCode(rawValue: "wiktionary"), record: record),
            try MergeFixture.word("moby", "Einspanner", ["ˈaɪnspɛnɚ"]),
        ])
        let entry = try #require(MergeFixture.entry(result, "Einspänner", .word))
        #expect(entry.pronunciations.map(\.label) == [.american, .original, .original])
        #expect(entry.pronunciations.map(\.ipa) == ["ˈaɪnˌspɛnɚ", "ˈaɪnʃpɛnɐ", "ˈaɪ̯nʃpɛnɐ"])
    }

    @Test
    internal func `REQ-IDX-3 a spelling in small letters comes before one with a capital`() throws {
        let result = try MergeFixture.merge([
            try MergeFixture.word("wiktionary", "START", ["stɑt"]),
            try MergeFixture.word("wiktionary", "start", ["stɑɹt"]),
            try MergeFixture.word("wiktionary", "stark", ["stɑɹk"]),
            try MergeFixture.word("wiktionary", "Stare", ["stɛɹ"]),
        ])
        // Other words keep the places of their text: S comes before s.
        #expect(result.entries.map(\.entry.spelling) == ["start", "START", "Stare", "stark"])
        // Two spellings of one search key tie as before: "halloween" shows *Halloween*.
        let eve = try MergeFixture.merge([
            try MergeFixture.word("moby", "hallowe'en", ["ˌhæloʊˈin"]),
            try MergeFixture.word("wiktionary", "Halloween", ["ˌhæləˈwin"]),
        ])
        #expect(eve.entries.map(\.entry.spelling) == ["Halloween", "hallowe'en"])
        #expect(eve.searchKeys.map(\.display) == ["Halloween"])
    }
}
