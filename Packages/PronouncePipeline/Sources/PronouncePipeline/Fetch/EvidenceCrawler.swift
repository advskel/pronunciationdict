import Foundation
import PronounceKit

/// Asks Wikipedia for the articles of some titles, and for the whole text of those that are pages
/// of several meanings, and keeps the raw answers as one dated snapshot (REQ-REV-8, D-444).
///
/// It asks as the crawl of the articles does (`WikipediaAPI`): 50 titles a request, one request at
/// a time, a few seconds apart. A server that refuses twice is left alone; the batches it did
/// answer stay in the work folder, and the next run goes on from there.
internal struct EvidenceCrawler {
    /// The name of the list of titles in the work folder.
    private static let titlesFile = "titles.txt"

    /// The start of the file names of the batches of articles.
    private static let leadsPrefix = "leads-"

    /// The start of the file names of the batches of pages of several meanings.
    private static let meaningsPrefix = "meanings-"

    /// What every request asks for: the text and the two properties the evidence needs.
    private static let common = [
        ("redirects", "1"), ("prop", "revisions|pageprops"), ("rvprop", "ids|timestamp|content"),
        ("rvslots", "main"), ("ppprop", "disambiguation|wikibase-shortdesc"),
    ]

    /// What makes the requests.
    internal let transport: any Transport

    /// What waits between requests, and when the server asks to.
    internal let pause: any Pause

    /// The repository's folder.
    internal let root: URL

    /// The snapshot's date, YYYY-MM-DD.
    internal let date: String

    /// Where each step is reported.
    internal let report: @Sendable (String) -> Void

    /// Asks about titles, or goes on where the last run stopped, and writes the snapshot.
    ///
    /// - Parameter titles: The titles; those of an interrupted run are asked instead.
    /// - Returns: The snapshot's path from the repository's folder, and its SHA-256.
    /// - Throws: `PipelineError` when a request fails, the server refuses twice, an answer is not
    ///   the API's, or a file cannot be written; `.writeFailed` when a snapshot of the same date
    ///   exists.
    internal func crawl(_ titles: [String]) async throws(PipelineError)
        -> (path: String, sha256: String)
    {
        let snapshot = CrawlSnapshot(
            root: root,
            source: PipelineConstants.wikipediaEvidence.rawValue,
            name: PipelineConstants.evidenceSnapshotPrefix + date
                + PipelineConstants.wikipediaSnapshotExtension,
            report: report
        )
        try snapshot.refuseToReplace()
        let api = WikipediaAPI(
            transport: transport,
            pause: pause,
            work: snapshot.work,
            attempts: PipelineConstants.evidenceAttempts,
            spacing: PipelineConstants.evidenceSpacing,
            report: report
        )
        if snapshot.list(Self.titlesFile).isEmpty {
            try snapshot.save(titles, as: Self.titlesFile)
        }
        let leads = try await snapshot.batches(
            of: snapshot.list(Self.titlesFile),
            size: PipelineConstants.evidenceTitles,
            prefix: Self.leadsPrefix
        ) { batch throws(PipelineError) in
            // The lead alone (section 0): a sentence or two of it is what the evidence shows.
            try await api.lines(
                Self.common + [("rvsection", "0"), ("titles", batch.joined(separator: "|"))])
        }
        var pages = WikipediaEvidence()
        for file in leads {
            try pages.read(FileManager.default.contents(atPath: file.path) ?? Data())
        }
        let meanings = try await snapshot.batches(
            of: pages.pagesOfMeanings,
            size: PipelineConstants.evidenceTitles,
            prefix: Self.meaningsPrefix
        ) { batch throws(PipelineError) in
            try await api.lines(Self.common + [("titles", batch.joined(separator: "|"))])
        }
        // The whole pages come last, so that a reader keeps them and not their first section.
        return try snapshot.finish(joining: leads + meanings)
    }
}
