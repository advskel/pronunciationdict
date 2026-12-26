import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of the `source` rows the real manifest gives: credits and the lists' rows (REQ-OUT-4,
/// D-117).
internal struct SourceRowsTests {
    @Test
    internal func `D-366 Misaki's credit lines say its data was converted and merged`() throws {
        let manifest = try Manifest.read(root: EvaluationTests.repository)
        let rows = SourceRows.rows(of: manifest).filter { $0.code.rawValue.hasPrefix("misaki") }
        #expect(rows.count == 2)
        for row in rows {
            // Apache 2.0 §4(b): a changed file says that it was changed.
            let notice = "; pronunciations converted to American English IPA and merged with "
            #expect(row.credit.hasSuffix(notice + "other sources"))
        }
    }

    @Test
    internal func `D-362 D-496 the lists of places and names have the last source rows`()
        throws
    {
        let manifest = try Manifest.read(root: EvaluationTests.repository)
        let rows = SourceRows.rows(of: manifest)
        let added = [
            PipelineConstants.usPlaces, PipelineConstants.wikidataBrandFacts,
            PipelineConstants.wikidataKnown, PipelineConstants.jmnedict,
            PipelineConstants.openAlex,
        ]
        #expect(rows.suffix(added.count).map(\.code) == added)
        for code in added {
            let row = try #require(rows.first { $0.code == code })
            let listed = try #require(manifest.sources.first { $0.code == code.rawValue })
            #expect(row.credit == listed.credit)
        }
        let lists = rows.filter { PipelineConstants.mergeLists.contains($0.code) }
        #expect(lists.map(\.rank) == [14, 15, 16, 17, 18, 19, 20, 21])
    }
}
