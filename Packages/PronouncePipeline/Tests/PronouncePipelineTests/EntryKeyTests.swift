import PronounceKit
import PronounceStore
import Testing

@testable import PronouncePipeline

/// Tests of entries' keys, order, and display text (REQ-IDX-1, -3, -4, P-KEY-4, D-226).
internal struct EntryKeyTests {
    @Test
    internal func `REQ-IDX-1 a word's keys are its search key and alternate key`() throws {
        let result = try MergeFixture.merge([
            try MergeFixture.word("misaki_gold", "Einspänner", ["ˈaɪnˌspɛnɚ"])
        ])
        #expect(result.entries.map(\.keys) == [["einspanner", "einspaenner"]])
    }

    @Test
    internal func `REQ-IDX-1 a US place is found by its name and postal abbreviation`() throws {
        let result = try MergeFixture.merge([
            try MergeFixture.specific(
                "wikipedia", "Peabody", .place, ["ˈpibədi"], context: "Peabody, Massachusetts"),
            try MergeFixture.specific(
                "wikipedia",
                "Washington",
                .place,
                ["ˈwɑʃɪŋtən"],
                context: "Washington, District of Columbia"
            ),
            try MergeFixture.specific(
                "wikipedia", "Paris", .place, ["ˈpɛɹɪs"], context: "Paris, France"),
            try MergeFixture.specific(
                "wikipedia", "Ed Koch", .person, ["ɛd ˈkɑtʃ"], context: "Ed Koch"),
            try MergeFixture.specific(
                "wikipedia", "Koch", .organization, ["kɑtʃ"], context: "Koch"),
        ])
        #expect(
            result.entries.map(\.keys) == [
                ["paris", "parisfrance"], ["peabody", "peabodymassachusetts", "peabodyma"],
                ["washington", "washingtondistrictofcolumbia", "washingtondc"],
                ["edkoch"], ["koch"],
            ])
        #expect(EntryKey.placeAlias(of: "Peabody") == nil)
        #expect(EntryKey.placeAlias(of: "Springfield, Ohio") == "springfieldoh")
    }

    @Test
    internal func `D-114 a US place's state is what follows the last comma (R1-52)`() {
        #expect(
            EntryKey.placeAlias(of: "Lead, Lawrence County, South Dakota")
                == "leadlawrencecountysd")
        // A state's name earlier in the context does not make a US place.
        #expect(EntryKey.placeAlias(of: "Georgia, Vermont, Canada") == nil)
        #expect(EntryKey.placeAlias(of: "Tbilisi, Georgia, Caucasus") == nil)
        #expect(EntryKey.placeAlias(of: "Virginia") == nil)
        #expect(EntryKey.placeAlias(of: "Paris,Texas") == nil)
    }

    @Test
    internal func `P-KEY-4 every state and the District of Columbia has its code`() {
        let codes = PipelineConstants.postalAbbreviations
        #expect(codes.count == 51)
        #expect(Set(codes.values).count == 51)
        #expect(codes.values.allSatisfy { $0.count == 2 && $0 == $0.uppercased() })
    }

    @Test
    internal func `REQ-IDX-3 entries sort by their kind's place, then kind, spelling, and context`()
        throws
    {
        let result = try MergeFixture.merge([
            try MergeFixture.specific(
                "wikipedia", "Koch", .organization, ["kɑtʃ"], context: "Koch"),
            try MergeFixture.specific(
                "wikipedia", "Peabody", .place, ["ˈpibədi"], context: "Peabody, Kansas"),
            try MergeFixture.specific(
                "wikipedia", "Peabody", .place, ["ˈpibədi"], context: "Peabody, Massachusetts"),
            try MergeFixture.name("misaki_gold", "Peabody", ["ˈpibədi"]),
            try MergeFixture.word("misaki_gold", "zebra", ["ˈzibɹə"]),
            try MergeFixture.word("misaki_gold", "Zulu", ["ˈzulu"]),
        ])
        // D-429: a word in small letters comes before one with a capital. D-399: Koch, the only
        // kind of its key, comes before the second kind of Peabody's.
        #expect(
            result.entries.map { "\($0.entry.spelling)|\($0.entry.context)" } == [
                "zebra|", "Zulu|", "Peabody|", "Koch|Koch", "Peabody|Peabody, Kansas",
                "Peabody|Peabody, Massachusetts",
            ])
        #expect(result.entries.map(\.sort) == Array(0..<6))
    }

    @Test
    internal func `REQ-IDX-4 a key shows the entry spelled as the key, or the plainest one`() throws
    {
        let result = try MergeFixture.merge([
            try MergeFixture.specific(
                "wikipedia", "Peabody", .place, ["ˈpibədi"], context: "Peabody, Massachusetts"),
            try MergeFixture.name("misaki_gold", "Peabody", ["ˈpiˌbɑdi"]),
            // D-226: "were" shows were, though we're sorts first, and "in" shows in, not i'n.
            try MergeFixture.word("misaki_gold", "we're", ["wɪɹ"]),
            try MergeFixture.word("misaki_gold", "were", ["wɝ"]),
            try MergeFixture.word("moby", "i'n", ["ɪn"]),
            try MergeFixture.word("misaki_gold", "in", ["ɪn"]),
            try MergeFixture.word("misaki_gold", "In.", ["ɪntʃ"]),
            // No entry is spelled "cant": the fewest capitals, apostrophes, hyphens, and periods.
            try MergeFixture.word("misaki_gold", "Can't", ["kænt"]),
            try MergeFixture.word("misaki_gold", "can't", ["kænt"]),
            try MergeFixture.word("moby", "c-a-n-t", ["ˌsiˌeɪˌɛnˈti"]),
            // Of texts as plain, the first entry in sort order: the word before the name.
            try MergeFixture.word("misaki_gold", "O'Neal", ["oʊˈnil"]),
            try MergeFixture.name("moby", "O’Neal", ["oʊˈnil"]),
        ])
        let display = Dictionary(
            uniqueKeysWithValues: result.searchKeys.map { ($0.key, $0.display) })
        #expect(display["peabody"] == "Peabody")
        #expect(display["peabodyma"] == "Peabody, Massachusetts")
        #expect(display["peabodymassachusetts"] == "Peabody, Massachusetts")
        #expect(display["were"] == "were")
        #expect(display["in"] == "in")
        #expect(display["cant"] == "can't")
        #expect(display["oneal"] == "O'Neal")
        #expect(result.searchKeys.map(\.key) == result.searchKeys.map(\.key).sorted())
    }

    @Test
    internal func `D-302 a spelling and a context with one key are weighed together`() throws {
        let result = try MergeFixture.merge([
            try MergeFixture.specific(
                "wikipedia", "ARYZTA", .organization, ["əˈɹɪztə"], context: "Aryzta"),
            try MergeFixture.specific(
                "wikipedia", "Baden-Powell", .person, ["ˈbeɪdən ˈpoʊəl"], context: "Baden Powell"),
            // The spelling stays when it is the plainer of the two.
            try MergeFixture.specific(
                "wikipedia", "Koch", .person, ["kɑtʃ"], context: "KOCH"),
        ])
        let display = Dictionary(
            uniqueKeysWithValues: result.searchKeys.map { ($0.key, $0.display) })
        #expect(display["aryzta"] == "Aryzta")
        #expect(display["badenpowell"] == "Baden Powell")
        #expect(display["koch"] == "Koch")
    }

    @Test
    internal func `D-238 a name's text comes before a possessive's that is as plain`() throws {
        let result = try MergeFixture.merge([
            try MergeFixture.word("misaki_gold", "james'", ["dʒeɪmz"]),
            try MergeFixture.name("misaki_gold", "James", ["dʒeɪmz"]),
            try MergeFixture.word("moby", "robert's", ["ˈɹɑbɚts"]),
            try MergeFixture.word("moby", "roberts'", ["ˈɹɑbɚts"]),
            try MergeFixture.name("misaki_gold", "Roberts", ["ˈɹɑbɚts"]),
            // A word spelled as its key keeps its small letters.
            try MergeFixture.word("misaki_gold", "brown", ["bɹaʊn"]),
            try MergeFixture.name("misaki_gold", "Brown", ["bɹaʊn"]),
            try MergeFixture.word("misaki_gold", "can't", ["kænt"]),
            try MergeFixture.word("moby", "cant", ["kænt"]),
            // Only a `name` entry: a person's spelling leaves the possessive in place.
            try MergeFixture.word("moby", "uri's", ["ˈjʊɹiz"]),
            try MergeFixture.specific(
                "wikipedia", "Uris", .person, ["ˈjʊɹɪs"], context: "Leon Uris"),
        ])
        let display = Dictionary(
            uniqueKeysWithValues: result.searchKeys.map { ($0.key, $0.display) })
        #expect(display["james"] == "James")
        #expect(display["roberts"] == "Roberts")
        #expect(display["brown"] == "brown")
        #expect(display["cant"] == "cant")
        #expect(display["uris"] == "uri's")
        #expect(DisplayText.isBetter("James", than: "james'", key: "james", isName: true))
        #expect(!DisplayText.isBetter("James", than: "james'", key: "james", isName: false))
        #expect(!DisplayText.isBetter("james'", than: "James", key: "james", isName: false))
        #expect(!DisplayText.isBetter("Brown", than: "brown", key: "brown", isName: true))
        #expect(ShortenedSpelling.isPossessiveOrClipped("’bout"))
        #expect(ShortenedSpelling.isPossessiveOrClipped("walkin'"))
        #expect(!ShortenedSpelling.isPossessiveOrClipped("o'clock"))
    }

    @Test
    internal func `D-226 capitals, apostrophes, hyphens, and periods are what a text is marked by`()
    {
        #expect(DisplayText.marks(in: "in") == 0)
        #expect(DisplayText.marks(in: "UP") == 2)
        // D-363: the J of a later word is not counted.
        #expect(DisplayText.marks(in: "O’Neal-Smith Jr.") == 6)
        #expect(DisplayText.marks(in: "sha'n't") == 2)
        // Every hyphen of P-KEY-5 and every apostrophe of P-KEY-2 counts, as PronounceKit
        // knows them; a space and an accent do not.
        #expect(DisplayText.marks(in: "a\u{2010}b\u{2013}c\u{02BC}d\u{2019}e") == 4)
        #expect(DisplayText.marks(in: "à la carte") == 0)
        #expect(DisplayText.isBetter("up", than: "UP", key: "up", isName: false))
        #expect(!DisplayText.isBetter("UP", than: "up", key: "up", isName: false))
        #expect(DisplayText.isBetter("to-day", than: "To-Day", key: "today", isName: false))
        // Texts that are as plain keep the one that came first, the first in sort order.
        #expect(!DisplayText.isBetter("to day", than: "today", key: "x", isName: false))
        #expect(!DisplayText.isBetter("today", than: "to day", key: "x", isName: false))
        // The text spelled as the key wins over a plainer one.
        #expect(DisplayText.isBetter("UP", than: "up", key: "UP", isName: false))
    }

    @Test
    internal func `D-363 a capital that begins a later word is not counted`() throws {
        #expect(DisplayText.marks(in: "Cherry Hill") == 1)
        #expect(DisplayText.marks(in: "Cherryhill") == 1)
        #expect(DisplayText.marks(in: "McDonald-Smith") == 4)
        #expect(DisplayText.marks(in: "To-Day") == 3)
        #expect(DisplayText.marks(in: "Abu Ayyub Al-Masri") == 3)
        #expect(!DisplayText.isBetter("Cherryhill", than: "Cherry Hill", key: "x", isName: false))
        let place = { (source: String, spelling: String, ipa: String, state: String) in
            try MergeFixture.specific(
                source, spelling, .place, [ipa], context: "\(spelling), \(state)")
        }
        let result = try MergeFixture.merge([
            try place("wikipedia", "Cherry Hill", "ˈtʃɛɹi ˈhɪl", "New Jersey"),
            try place("generated", "Cherryhill", "ˈtʃɛɹiˌhɪl", "Pennsylvania"),
        ])
        let display = Dictionary(
            uniqueKeysWithValues: result.searchKeys.map { ($0.key, $0.display) })
        // The two tie, and the first in sort order shows.
        #expect(display["cherryhill"] == "Cherry Hill")
    }

    @Test
    internal func `D-363 a common word keeps its display against a name of its letters`() throws {
        #expect(!DisplayText.isBetter("Allday", than: "all-day", key: "allday", isName: true))
        #expect(DisplayText.isBetter("a mite", than: "Amite", key: "amite", isName: false))
        let result = try MergeFixture.merge([
            try MergeFixture.word("moby", "all-day", ["ˈɔlˈdeɪ"]),
            try MergeFixture.specific(
                "wikipedia", "Allday", .person, ["ˈɔldeɪ"], context: "Peter Allday"),
            try MergeFixture.word("moby", "a mite", ["ə ˈmaɪt"]),
            try MergeFixture.specific(
                "wikipedia", "Amite", .place, ["ˈeɪmit"], context: "Amite, Louisiana"),
        ])
        let display = Dictionary(
            uniqueKeysWithValues: result.searchKeys.map { ($0.key, $0.display) })
        #expect(display["allday"] == "all-day")
        #expect(display["amite"] == "a mite")
    }
}
