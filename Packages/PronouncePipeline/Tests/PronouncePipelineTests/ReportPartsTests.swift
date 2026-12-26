import Foundation
import PronounceKit
import PronounceStore
import Testing

@testable import PronouncePipeline

/// Tests of the report's parts: the coverage table, the disagreements, and the `source` rows
/// (REQ-OUT-2 to -4, D-116 to D-118).
internal struct ReportPartsTests {
    /// Merges records with no name list or word rank.
    ///
    /// - Parameter records: The records.
    /// - Returns: The entries.
    /// - Throws: `PipelineError` when the merge fails.
    private static func entries(_ records: [SourcedRecord]) throws -> [IndexedEntry] {
        try Merger(names: NameLists(surnames: [], givenNames: []), wordRanks: [:])
            .merge(records).entries
    }

    @Test
    internal func `D-116 a place of several words is covered when each word is`() {
        let spellings: Set<String> = ["martha's", "vineyard", "lee", "salem"]
        let items = ["Martha's Vineyard", "Winston-Salem", "Lee", "Salem-Lee", "Nowhere"]
        #expect(CoverageTable.share(items, isPlace: true, in: spellings) == 60)
        #expect(CoverageTable.share(items, isPlace: false, in: spellings) == 20)
        #expect(CoverageTable.share([], isPlace: false, in: spellings).isZero)
    }

    @Test
    internal func `REQ-OUT-3 the table has a column for each source, family of two, and all`()
        throws
    {
        let records = [
            try MergeFixture.word("misaki_gold", "lead", ["lid"]),
            try MergeFixture.word("misaki_silver", "read", ["ɹid"]),
            try MergeFixture.word("cmudict", "lead", ["lid"]),
        ]
        let table = CoverageTable(records: records, entries: try Self.entries(records))
        #expect(
            table.columns.map(\.title) == [
                "misaki_gold", "misaki_silver", "cmudict", "misaki family", "all",
            ])
        let list = TestList(
            title: "Words", items: ["lead", "read"], isPlace: false, notes: ["1.0", "2.0", "3.0"])
        let lines = table.markdown([list])
        #expect(
            lines.last == "| Words | 2 | 50.0 | 50.0 | 50.0 | 100.0 | 100.0 | 1.0 | 2.0 | 3.0 |")
    }

    @Test
    internal func `D-118 a disagreement is a first form that some family lacks`() throws {
        let records = [
            try MergeFixture.word("misaki_gold", "peabody", ["ˈpiˌbɑdi"]),
            try MergeFixture.word("cmudict", "peabody", ["ˈpibədi"]),
            try MergeFixture.word("misaki_gold", "lead", ["lid", "lɛd"]),
            try MergeFixture.word("cmudict", "lead", ["lɛd", "lid"]),
            try MergeFixture.word("misaki_gold", "either", ["ˈiðɚ"]),
            try MergeFixture.word("amepd", "either", ["ˈiðɚ", "ˈaɪðɚ"]),
            try MergeFixture.word("cmudict", "alone", ["əˈloʊn"]),
        ]
        let disagreements = Disagreements(entries: try Self.entries(records))
        #expect(disagreements.items.map(\.entry.entry.spelling) == ["peabody"])
        #expect(disagreements.countsByPair.map(\.pair) == ["misaki first, cmu lacking"])
        let first = try #require(disagreements.items.first)
        #expect(
            Disagreements.line(first)
                == "peabody\tword\t\tˈpiˌbɑdi (misaki_gold); ˈpibədi (cmudict)")
        #expect(disagreements.mostPopular(["peabody": 9]).count == 1)
    }

    @Test
    internal func `REQ-OUT-3 a list's size is written in plain digits in every region (R1-49)`()
        throws
    {
        let records = [try MergeFixture.word("cmudict", "w1000", ["lid"])]
        let table = CoverageTable(records: records, entries: try Self.entries(records))
        let items = (1_000...2_233).map { "w\($0)" }
        let list = TestList(title: "Words", items: items, isPlace: false, notes: ["1", "2", "3"])
        #expect(table.markdown([list]).last == "| Words | 1234 | 0.1 | 0.1 | 1 | 2 | 3 |")
    }

    @Test
    internal func `REQ-OUT-3 the report says which cells differ from the notes, and why (R1-53)`()
        throws
    {
        let records = [
            try MergeFixture.word("misaki_gold", "lead", ["lid"]),
            try MergeFixture.word("misaki_silver", "read", ["ɹid"]),
            try MergeFixture.word("cmudict", "lead", ["lid"]),
            try MergeFixture.word("amepd", "read", ["ɹid"]),
        ]
        let table = CoverageTable(records: records, entries: try Self.entries(records))
        let list = { (title: String, notes: [String]) in
            TestList(title: title, items: ["lead", "read"], isPlace: false, notes: notes)
        }
        // CMUdict alone has half, the notes say all, and that is the family's figure: the case
        // of the top 100,000 words, 66.5 against 66.8 (D-136).
        let lines = table.notesComparison([
            list("Family", ["100.0", "100.0", "9"]), list("Same", ["100.0", "50.0", "9"]),
            list("Other", ["99.0", "75.0", "9"]),
            TestList(title: "Missing", items: [], isPlace: false, notes: ["1", "2", "3"]),
        ])
        #expect(
            lines.first
                == "Against the design notes' figures (D-116, D-136): their \"Misaki only\" is "
                + "the `misaki family` column here, and their \"CMUdict only\" is the `cmudict` "
                + "column here. Cells that differ:")
        #expect(
            lines.filter { $0.hasPrefix("- ") } == [
                "- Family, CMUdict only: 50.0 here, 100.0 in the notes. 100.0 is this table's "
                    + "figure for the `cmu family`, every source of the family together, so the "
                    + "notes' figure for this row is the family's.",
                "- Other, Misaki only: 100.0 here, 99.0 in the notes.",
                "- Other, CMUdict only: 50.0 here, 75.0 in the notes. The `cmu family` column, "
                    + "every source of the family together, gives 100.0.",
            ])
        // R2-42: the `all` column is every source of the build, and without all five of the
        // notes' dictionaries nothing stands against their "all five".
        #expect(
            lines.last?.hasPrefix(
                "The `all` column holds every merged entry, from every source of this build "
                    + "(misaki_gold, misaki_silver, amepd, cmudict), so it is not the notes' "
                    + "\"all five\".") == true)
        #expect(
            lines.contains(
                "Nothing here stands against the notes' \"all five\": this build lacks "
                    + "wiktionary of the five dictionaries they measured (REQ-OUT-3)."))
        let same = table.notesComparison([list("Same", ["100.0", "50.0", "9"])])
        #expect(same.first?.hasSuffix("column here. Every such cell matches.") == true)
        #expect(same.count == 5)
    }

    @Test
    internal func `REQ-OUT-3 the report names only the columns the build has (R1-53)`() throws {
        let list = { (title: String, notes: [String]) in
            TestList(title: title, items: ["lead", "read"], isPlace: false, notes: notes)
        }
        // A build names only the columns it has, and says so when it has neither.
        let gold = [try MergeFixture.word("misaki_gold", "lead", ["lid"])]
        let alone = CoverageTable(records: gold, entries: try Self.entries(gold))
        #expect(alone.notesComparison([list("Same", ["1", "2", "3"])]).count == 1)
        let both = [gold[0], try MergeFixture.word("cmudict", "lead", ["lid"])]
        let noFamily = CoverageTable(records: both, entries: try Self.entries(both))
        let intro = noFamily.notesComparison([list("Same", ["1", "50.0", "3"])]).first
        #expect(
            intro
                == "Against the design notes' figures (D-116, D-136): their \"CMUdict only\" is "
                + "the `cmudict` column here. Every such cell matches.")
    }

    @Test
    internal func `REQ-OUT-3 the notes' all five stands against a column of the five dictionaries`()
        throws
    {
        // Moby is not one of the five the notes measured: zebra counts in `all` only (R2-42).
        let records = [
            try MergeFixture.word("misaki_gold", "lead", ["lid"]),
            try MergeFixture.word("misaki_silver", "read", ["ɹid"]),
            try MergeFixture.word("wiktionary", "lead", ["lid"]),
            try MergeFixture.word("amepd", "read", ["ɹid"]),
            try MergeFixture.word("cmudict", "lead", ["lid"]),
            try MergeFixture.word("moby", "zebra", ["ˈzibɹə"]),
        ]
        let table = CoverageTable(records: records, entries: try Self.entries(records))
        #expect(
            table.columns.map(\.title) == [
                "misaki_gold", "misaki_silver", "wiktionary", "amepd", "cmudict", "moby",
                "misaki family", "cmu family", "five dictionaries", "all",
            ])
        let items = ["lead", "read", "zebra", "quux"]
        let list = TestList(
            title: "Words", items: items, isPlace: false, notes: ["1", "2", "60.0"])
        let row = try #require(table.markdown([list]).last)
        #expect(row.hasSuffix("| 50.0 | 50.0 | 50.0 | 75.0 | 1 | 2 | 60.0 |"))
        let lines = table.notesComparison([list])
        #expect(lines.contains("- Words: 50.0 here, 60.0 in the notes."))
        #expect(
            lines.contains { line in
                line.hasPrefix(
                    "The `five dictionaries` column holds the spellings of the notes' five "
                        + "dictionaries, Misaki gold and silver, Wiktionary, AmEPD, and CMUdict, "
                        + "so it stands against their \"all five\" (REQ-OUT-3).")
            })
        #expect(
            lines.last?.hasPrefix(
                "The `all` column holds every merged entry, from every source of this build "
                    + "(misaki_gold, misaki_silver, wiktionary, amepd, cmudict, moby), so it is "
                    + "not the notes' \"all five\".") == true)
        #expect(!lines.contains { $0.hasPrefix("Nothing here stands against") })
    }

    @Test
    internal func `D-118 the pair names the first pronunciation's best family (R1-52)`() throws {
        // The first pronunciation comes from CMUdict and Misaki gold, whose family ranks higher.
        let records = [
            try MergeFixture.word("cmudict", "aa", ["ˈɑbi"]),
            try MergeFixture.word("misaki_gold", "aa", ["ˈɑbi"]),
            try MergeFixture.word("moby", "aa", ["ˈɑbə"]),
            try MergeFixture.specific(
                "wikipedia", "Łódź", .place, ["wutʃ"], context: "Łódź, Poland"),
        ]
        let original = RecordPronunciation(
            ipa: "wutɕ", language: try #require(LanguageTag("pl")), label: .original)
        let polish = MergeFixture.make(
            "voa",
            try Record(
                spelling: "Łódź", kind: .topic, pronunciations: [original], context: "Łódź"))
        let disagreements = Disagreements(entries: try Self.entries(records + [polish]))
        #expect(disagreements.countsByPair.map(\.pair) == ["misaki first, moby lacking"])
        #expect(disagreements.items.map(\.family) == ["misaki"])
        #expect(disagreements.items.map(\.lacking) == [["moby"]])
    }

    @Test
    internal func `D-118 the most popular disagreements come first`() throws {
        let records = try ["aa", "bb", "cc"].flatMap { spelling in
            [
                try MergeFixture.word("misaki_gold", spelling, ["ˈɑbi"]),
                try MergeFixture.word("cmudict", spelling, ["ˈɑbə"]),
            ]
        }
        let disagreements = Disagreements(entries: try Self.entries(records))
        let ordered = disagreements.mostPopular(["bb": 50, "cc": 50, "aa": 3])
        #expect(ordered.map(\.entry.entry.spelling) == ["bb", "cc", "aa"])
    }

    @Test
    internal func `D-117 every list's code is a source code, as the Census lists' are (R1-42)`() {
        let merge: [SourceCode] = PipelineConstants.mergeLists
        #expect(
            merge.map(\.rawValue) == [
                "census_last_names", "census_first_names", "word_frequency", "us_places",
                "wikidata_brand_facts", "wikidata_known", "jmnedict", "openalex",
            ])
        let tests: [SourceCode] = [
            PipelineConstants.testSurnames, PipelineConstants.testGivenNames,
            PipelineConstants.testCities,
        ]
        #expect(tests.map(\.rawValue) == ["test_surnames", "test_given_names", "test_cities"])
    }

    @Test
    internal func `D-117 pronunciation sources keep their rank, and the merge's lists follow`()
        throws
    {
        let source = { (code: String) in
            #"{"code": "\#(code)", "name": "N", "url": "u", "version": "v", "license": "l", "#
                + #""credit": "c", "files": []}"#
        }
        let codes = ["census_last_names", "test_cities", "cmudict", "word_frequency", "override"]
        let json =
            #"{"date": "2026-12-13", "sources": ["# + codes.map(source).joined(separator: ",")
            + "]}"
        let rows = SourceRows.rows(of: try Manifest.read(Data(json.utf8)))
        #expect(
            rows.map(\.code.rawValue) == [
                "census_last_names", "cmudict", "word_frequency", "override",
            ])
        #expect(rows.map(\.rank) == [14, 9, 15, 1])
    }
}
