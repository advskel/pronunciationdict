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
    internal func `D-362 the place list has a source row after the other lists, with its credit`()
        throws
    {
        let manifest = try Manifest.read(root: EvaluationTests.repository)
        let rows = SourceRows.rows(of: manifest)
        let places = try #require(rows.last)
        #expect(places.code == PipelineConstants.usPlaces)
        let listed = try #require(
            manifest.sources.first { $0.code == PipelineConstants.usPlaces.rawValue })
        #expect(places.credit == listed.credit)
        let lists = rows.filter { PipelineConstants.mergeLists.contains($0.code) }
        #expect(lists.map(\.rank) == [12, 13, 14, 15])
    }
}
