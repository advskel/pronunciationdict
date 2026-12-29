import PronounceFlow
import Testing

@testable import PronouncePipeline

/// Tests of what Data Sources says of the licenses and credits that the real manifest gives the
/// `source` table (REQ-UI-19, D-257, D-496, `09` §2).
internal struct SourceLicensesTests {
    @Test
    internal func `D-257 every license a source row can hold is named in words`() throws {
        let manifest = try Manifest.read(root: EvaluationTests.repository)
        let rows = SourceRows.rows(of: manifest)
        #expect(!rows.isEmpty)
        for row in rows {
            // A code, such as CC0-1.0, has no space and shows as itself unless the screen names
            // it; a license already in words, such as "Public domain (US government work)", is
            // shown as stored.
            let isInWords = row.license.contains(" ")
            let isNamed = DisplayTexts.licenseName(of: row.license) != row.license
            #expect(
                isInWords || isNamed,
                """
                \(row.code.rawValue)'s license \(row.license) would show as a code on Data \
                Sources: name it in DisplayTexts.licenseNameText(of:) and the String Catalog
                """)
        }
    }

    @Test
    internal func `D-496 JMnedict's row links its documentation and gives its license's address`()
        throws
    {
        let manifest = try Manifest.read(root: EvaluationTests.repository)
        let rows = SourceRows.rows(of: manifest)
        let row = try #require(rows.first { $0.code == PipelineConstants.jmnedict })
        // `09` §2: the Group's license page asks an app for links to its documentation and its
        // license. The row's link is the first; the credit line, which the screen shows as plain
        // text, gives the second.
        #expect(row.url == "https://www.edrdg.org/enamdict/enamdict_doc.html")
        #expect(row.credit.contains("www.edrdg.org/edrdg/licence.html"))
    }
}
