import Foundation

/// Runs `fetch evidence` (`05` §1, REQ-REV-8): asks Wikipedia about every description the AI
/// wrote that no pinned snapshot answers yet.
internal struct EvidenceFetchRunner {
    /// What makes the requests.
    internal let transport: any Transport

    /// What waits between requests, and when the server asks to.
    internal let pause: any Pause

    /// The repository's folder.
    internal let root: URL

    /// The date of a new snapshot.
    internal let date: String

    /// Where each step is reported.
    internal let report: @Sendable (String) -> Void

    /// Asks, and writes the snapshot.
    ///
    /// - Returns: The lines to print.
    /// - Throws: `PipelineError` when the dictionary or a pinned snapshot cannot be read, or the
    ///   crawl fails.
    internal func run() async throws(PipelineError) -> [String] {
        let known = try WikipediaEvidence.read(root: root, manifest: try Manifest.read(root: root))
        let titles = try await DescribedDictionary.read(root: root).titles(besides: known)
        guard !titles.isEmpty else {
            return ["Every description's title is in the pinned snapshots."]
        }
        report("\(titles.count) titles to ask about")
        let crawler = EvidenceCrawler(
            transport: transport, pause: pause, root: root, date: date, report: report)
        let snapshot = try await crawler.crawl(titles)
        return [
            "wrote \(snapshot.path), SHA-256 \(snapshot.sha256). Pin it in "
                + "\(PipelineConstants.manifestPath) as a file of the source "
                + "\(PipelineConstants.wikipediaEvidence.rawValue), beside those it has, and move "
                + "the manifest's date (D-97, REQ-REV-8)."
        ]
    }
}
