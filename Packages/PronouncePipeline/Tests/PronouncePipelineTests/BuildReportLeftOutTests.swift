import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of what the build's report says of the AI answers that a source overrules or doubts
/// (REQ-OUT-2, D-352, D-366).
internal struct BuildReportLeftOutTests {
    /// The report of a merge.
    ///
    /// - Parameter records: The records to merge.
    /// - Returns: The report's text.
    /// - Throws: `PipelineError` when the merge fails.
    private static func report(of records: [SourcedRecord]) throws -> String {
        let merged = try MergeFixture.merge(records)
        return BuildReport(
            dataVersion: "2026-12-15",
            sources: [],
            nameLists: [],
            merged: merged,
            disagreements: Disagreements(entries: merged.entries),
            coverage: CoverageTable(records: records, entries: merged.entries),
            lists: []
        )
        .markdown
    }

    @Test
    internal func `D-352 an AI place answer in a sourced place's context is left out`() throws {
        let records = [
            try MergeFixture.specific(
                "wikipedia", "Melle", .place, ["ˈmɛli"], context: "New Melle, Missouri"),
            try MergeFixture.specific(
                "generated", "New Melle", .place, ["ˌnu ˈmɛl"], context: "New Melle, Missouri"),
            try MergeFixture.specific(
                "generated", "Melle", .place, ["mɛl"], context: "New Melle, Missouri"),
            // Another context, or a word, is kept.
            try MergeFixture.specific(
                "generated", "New Melle", .place, ["ˌnu ˈmɛl"], context: "New Melle, Iowa"),
            try MergeFixture.word("generated", "melle", ["mɛl"]),
        ]
        let merged = try MergeFixture.merge(records)
        #expect(merged.generatedPlacesLeftOut == 2)
        let melle = merged.entries.map(\.entry).filter { $0.context == "New Melle, Missouri" }
        #expect(melle.map(\.spelling) == ["Melle"])
        #expect(melle.first?.pronunciations.map(\.ipa) == ["ˈmɛli"])
        #expect(merged.entries.contains { $0.entry.context == "New Melle, Iowa" })
        #expect(
            try Self.report(of: records).contains(
                "AI place answers left out, a place record from another source having their "
                    + "context (D-352): 2."))
    }

    @Test
    internal func `D-366 the report counts AI answers whose consonants differ from a full name's`()
        throws
    {
        let person = { (name: String, ipa: String) in
            try MergeFixture.specific("wikipedia", name, .person, [ipa], context: name)
        }
        let records = [
            try person("Laura Branigan", "ˈlɔɹə ˈbɹænɪɡən"),
            try person("Paul Kagame", "ˈpɔl kəˈɡɑmeɪ"),
            try person("Ed Ng", "ˈɛd ˈɪŋ"),
            // The same consonants with other vowels and stress agree; other consonants do not.
            try MergeFixture.name("generated", "Branigan", ["ˈbɹænɪɡæn"]),
            try MergeFixture.name("generated", "Kagame", ["kəˈdʒɑmi"]),
            // A key of two letters, and a name no full name holds, are not compared.
            try MergeFixture.name("generated", "Ng", ["ɛn"]),
            try MergeFixture.name("generated", "Smithers", ["ˈsmɪðɚz"]),
            // A sourced pronunciation of the one word is not an AI answer.
            try MergeFixture.name("wikipedia", "Laura", ["ˈlɔɹə"]),
        ]
        let check = InsideNameCheck(entries: try MergeFixture.merge(records).entries.map(\.entry))
        #expect(check.compared == 2 && check.differing == 1)
        #expect(
            try Self.report(of: records).contains(
                "inside a sourced entry of several words (D-366): 1 of 2 compared."))
    }
}
