import Foundation

/// Crawls Wikipedia's API for the lead section of every article that uses `{{IPAc-en}}`, and
/// keeps the raw responses as one dated, compressed snapshot (D-24, D-155, REQ-SRC-1, -2, -4).
///
/// It lists the articles 500 a request, then asks for their leads 50 titles a request, one
/// request at a time, with `maxlag` and the tool's User-Agent. Each batch of leads is saved in a
/// work folder as it arrives, so an interrupted crawl resumes there; when every batch is in, the
/// responses are joined, one a line, into the snapshot, and the work folder is removed.
internal struct WikipediaCrawler {
    /// The name of the list of titles in the work folder.
    private static let titlesFile = "titles.txt"

    /// The start of each batch's file name in the work folder.
    private static let batchPrefix = "leads-"

    /// What makes the requests.
    internal let transport: any Transport

    /// What waits when the server asks to.
    internal let pause: any Pause

    /// The repository's folder.
    internal let root: URL

    /// The snapshot's date, YYYY-MM-DD: the day the crawl is made.
    internal let date: String

    /// Where each step is reported.
    internal let report: @Sendable (String) -> Void

    /// The snapshot and its work folder.
    private var snapshot: CrawlSnapshot {
        CrawlSnapshot(
            root: root,
            source: PipelineConstants.wikipedia.rawValue,
            name: PipelineConstants.wikipediaSnapshotPrefix + date
                + PipelineConstants.wikipediaSnapshotExtension,
            report: report
        )
    }

    /// What asks Wikipedia.
    private var api: WikipediaAPI {
        WikipediaAPI(transport: transport, pause: pause, work: snapshot.work)
    }

    /// Crawls, or resumes a crawl, and writes the snapshot.
    ///
    /// - Returns: The snapshot's path from the repository's folder, and its SHA-256.
    /// - Throws: `PipelineError` when a request fails, the server keeps asking to wait, an
    ///   answer is not the API's, or a file cannot be written; `.writeFailed` when a snapshot of
    ///   the same date exists, which a crawl never replaces (R2-36).
    internal func crawl() async throws(PipelineError) -> (path: String, sha256: String) {
        try snapshot.refuseToReplace()
        let files = try await snapshot.batches(
            of: try await titles(),
            size: PipelineConstants.wikipediaLeadBatch,
            prefix: Self.batchPrefix
        ) { batch throws(PipelineError) in
            try await api.lines([
                ("prop", "revisions|pageprops"), ("rvprop", "ids|timestamp|content"),
                ("rvslots", "main"), ("rvsection", "0"),
                ("ppprop", "disambiguation|wikibase-shortdesc"),
                ("titles", batch.joined(separator: "|")),
            ])
        }
        return try snapshot.finish(joining: files)
    }

    /// The titles of the articles that use the template, listed once and kept in the work
    /// folder.
    ///
    /// - Returns: The titles, in the API's order.
    /// - Throws: `PipelineError` when a request fails or an answer is not the API's.
    private func titles() async throws(PipelineError) -> [String] {
        let known = snapshot.list(Self.titlesFile)
        guard known.isEmpty else {
            return known
        }
        var titles: [String] = []
        var next: [(String, String)] = []
        repeat {
            let items = [
                ("list", "embeddedin"), ("eititle", PipelineConstants.wikipediaTemplate),
                ("einamespace", "0"), ("eilimit", String(PipelineConstants.wikipediaListBatch)),
            ]
            let answer = try WikipediaAPI.object(try await api.request(items + next))
            let listed = (answer["query"] as? [String: Any])?["embeddedin"] as? [[String: Any]]
            titles += (listed ?? []).compactMap { $0["title"] as? String }
            next = WikipediaAPI.continuation(of: answer)
            report("listed \(titles.count) articles")
        } while !next.isEmpty
        try snapshot.save(titles, as: Self.titlesFile)
        return titles
    }
}
