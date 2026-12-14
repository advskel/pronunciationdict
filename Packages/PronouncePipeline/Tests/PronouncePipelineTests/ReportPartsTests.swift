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
        #expect(rows.map(\.rank) == [12, 9, 13, 1])
    }
}
