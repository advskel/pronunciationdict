import Foundation

/// Runs `fetch evidence` (`05` §1, REQ-REV-8): asks Wikipedia about every description the AI
/// wrote that no pinned snapshot answers yet, and more about those that `contexts` left open
/// (D-449).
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
        let dictionary = try await DescribedDictionary.read(root: root)
        let titles = dictionary.titles(besides: known)
        let crawler = EvidenceCrawler(
            transport: transport, pause: pause, root: root, date: date, report: report)
        let answers = try DescriptionAnswers.read(
            folder: root.appendingPathComponent(PipelineConstants.reviewFolder),
            path: PipelineConstants.reviewFolder)
        let open = dictionary.entries.filter { entry in
            let key = DescriptionKey(entry)
            return entry.isFromAI && answers.isLeftOpen(key) && !answers.sawCloserEvidence(key)
        }
        guard !titles.isEmpty || !open.isEmpty else {
            return ["Every description's title is in the pinned snapshots."]
        }
        report("\(titles.count) titles to ask about, \(open.count) descriptions left open (D-449)")
        let snapshot =
            open.isEmpty
            ? try await crawler.crawl(titles)
            : try await crawler.crawlCloser(open, titles: titles, known: known)
        return [
            "wrote \(snapshot.path), SHA-256 \(snapshot.sha256). Pin it in "
                + "\(PipelineConstants.manifestPath) as a file of the source "
                + "\(PipelineConstants.wikipediaEvidence.rawValue), beside those it has, and move "
                + "the manifest's date (D-97, REQ-REV-8)."
        ]
    }
}
