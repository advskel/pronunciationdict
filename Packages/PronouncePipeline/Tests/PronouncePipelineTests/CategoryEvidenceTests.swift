import Foundation
import PronounceKit
import PronounceStore
import Testing

@testable import PronouncePipeline

/// Tests of what a build knows for the category step beyond the entries (REQ-CAT-1, REQ-CAT-3,
/// REQ-CAT-7).
internal struct CategoryEvidenceTests {
    /// Wikidata's description of one brand.
    private static let brandFacts = """
        {"results": {"bindings": [{"item": {"value": "Q1"}, "label": {"value": "Läderach"},
        "n": {"value": "6"}, "description": {"value": "Swiss chocolate manufacturer"}}]}}
        """

    /// One line of an accepted chunk.
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - ipa: The pronunciation.
    /// - Returns: The line.
    private static func line(_ spelling: String, _ ipa: String) -> Data {
        let start = #"{"spelling": "\#(spelling)", "kind": "word", "prons": "#
        return Data(
            (start + #"[{"ipa": "\#(ipa)", "lang": "en-US", "tags": [], "reviewed": false}]}"#
                + "\n").utf8)
    }

    /// A repository with an accepted chunk of each of three lists, a brand's description, and a
    /// fictional name that CMUdict has as a word.
    ///
    /// - Returns: The repository.
    /// - Throws: An error when a file cannot be written.
    private static func root() throws -> TemporaryRoot {
        let root = try BuildFixture.root(
            overrides: "",
            adding: [
                "generated": ("", Data()),
                "wikidata_brand_facts": ("facts.json", Data(brandFacts.utf8)),
                "wikidata_universes": (
                    "universes.json",
                    WikidataRowsTests.answer([
                        WikidataRows.Row(
                            item: "Q1", label: "Abbott", count: 38, universe: "Star Wars Legends")
                    ])
                ),
                "wikidata_pokemon": (
                    "pokemon.json", WikidataRowsTests.answer([(label: "Snorlax", count: 30)])
                ),
                "mtgjson_types": ("types.json", Data(#"{"data": {}}"#.utf8)),
            ])
        try root.write(
            Data("universe\tseries\tscope\nStar Wars Legends\tStar Wars\tevery\n".utf8),
            to: PipelineConstants.seriesTablePath)
        try root.write(Data("name\tseries\n".utf8), to: PipelineConstants.fictionalNamesPath)
        try root.write(line("Läderach", "ˈlɛdəˌɹɑk"), to: "data/generated/brands-1.jsonl")
        try root.write(line("Humira", "hjuˈmɪɹə"), to: "data/generated/drugs-1.jsonl")
        try root.write(line("Bilbo", "ˈbɪlboʊ"), to: "data/generated/fiction-1.jsonl")
        return root
    }

    @Test
    internal func `REQ-CAT-1 a build gives the AI answers their lists' kinds`() async throws {
        let root = try Self.root()
        _ = try BuildRunner(root: root.url).run()
        let reader = try DictionaryReader(url: BuildFixture.dictionary(root))
        let brand = try await reader.entries(forKey: "laderach")
        #expect(brand.map(\.kind) == [.brand])
        #expect(brand.first?.detail == "Swiss chocolate manufacturer")
        #expect(try await reader.entries(forKey: "humira").map(\.kind) == [.medicine])
        // REQ-CAT-7: CMUdict's word gains its series, last.
        let abbott = try await reader.entries(forKey: "abbott")
        #expect(abbott.count == 2)
        #expect(abbott.last?.kind == .fiction)
        #expect(abbott.last?.context == "Star Wars")
        // REQ-CAT-3: the list `fiction` decides nothing, so its name is asked.
        let asked = try #require(root.text(PipelineConstants.uncategorizedPath))
        #expect(asked.contains(#""key":"bilbo""#))
    }

    @Test
    internal func `REQ-CAT-1 a brand Wikidata does not describe is still a brand`() throws {
        let record = try MergeFixture.word("generated", "Zorbel", ["ˈzɔɹbəl"]).record
        let evidence = CategoryEvidence(
            ordinaryWords: [ExactText("lead")],
            chunks: AcceptedChunks(chunks: [
                (name: ChunkName(list: .brands, number: 1), records: [record]),
                (name: ChunkName(list: .words, number: 1), records: [record]),
            ]),
            brands: [:]
        )
        #expect(evidence.lists == [ExactText("zorbel"): ListCategory(kind: .brand, detail: nil)])
        #expect(evidence.fictionAnswers.isEmpty)
        #expect(evidence.ordinaryWords == [ExactText("lead")])
    }
}
