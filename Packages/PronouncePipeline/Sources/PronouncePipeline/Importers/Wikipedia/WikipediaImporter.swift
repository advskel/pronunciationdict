import Foundation
import PronounceKit

/// Imports Wikipedia from its snapshot: one record for each spelling and kind an article
/// pronounces, with the article's title as context and reference (`05` §3, D-155 to D-167).
///
/// It reads the snapshot as a stream, one response a line, and only its own file (REQ-IMP-3).
internal struct WikipediaImporter {
    /// Imports the snapshot.
    ///
    /// - Parameters:
    ///   - url: The snapshot, already checked against the manifest.
    ///   - file: Its path from the repository's folder, for errors.
    /// - Returns: The records, the rows rejected or skipped, the count of articles read, and the
    ///   infoboxes seen.
    /// - Throws: `PipelineError.unreadableFile` when the snapshot cannot be read.
    internal func importRows(at url: URL, file: String) throws(PipelineError) -> ImportResult {
        var pages: [WikipediaPage] = []
        let decoder = JSONDecoder()
        try GzipLineStream(url: url, path: file).forEachLine { line throws(PipelineError) in
            guard let response = try? decoder.decode(WikipediaResponse.self, from: line) else {
                throw PipelineError.unreadableFile(
                    file: file, reason: "a line is not one of the API's answers")
            }
            pages += response.query?.pages ?? []
        }
        return importPages(pages)
    }

    /// Imports pages.
    ///
    /// - Parameter pages: The pages, in the snapshot's order.
    /// - Returns: The records, the rows rejected or skipped, the count of pages read, and the
    ///   infoboxes seen.
    internal func importPages(_ pages: [WikipediaPage]) -> ImportResult {
        var records: [Record] = []
        var rejects: [RejectedRow] = []
        var infoboxes: [String: InfoboxTally] = [:]
        for page in pages {
            let article = WikipediaArticle(page: page)
            records += article.records
            rejects += article.rejects
            if let infobox = article.infobox {
                infoboxes[infobox.name, default: InfoboxTally(count: 0, kind: infobox.kind)]
                    .count += 1
            }
        }
        var result = ImportResult(
            rowsRead: pages.count,
            records: records,
            rejects: rejects,
            nullsSkipped: 0,
            flapsWithoutT: []
        )
        result.infoboxes = infoboxes
        return result
    }
}
