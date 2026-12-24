import Foundation
import PronounceKit

/// Asks Wikipedia for the articles of some titles, and for the whole text of those that are pages
/// of several meanings, and keeps the raw answers as one dated snapshot (REQ-REV-8, D-444).
///
/// It asks as the crawl of the articles does (`WikipediaAPI`): 50 titles a request, one request at
/// a time, a few seconds apart. A server that refuses twice is left alone; the batches it did
/// answer stay in the work folder, and the next run goes on from there.
internal struct EvidenceCrawler {
    /// The name of the list of titles in the work folder; that of a step's own list has the
    /// step's prefix before it.
    private static let titlesFile = "titles.txt"

    /// The start of the file names of the batches of articles.
    private static let leadsPrefix = "leads-"

    /// The start of the file names of the batches of pages of several meanings.
    private static let meaningsPrefix = "meanings-"

    /// The start of the file names of the batches of articles that pages of meanings name.
    private static let namedPrefix = "named-"

    /// The start of the file names of the batches of whole articles.
    private static let wholePrefix = "whole-"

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

    /// The second round's view of what Wikipedia answered, without Wiktionary, which no title
    /// depends on.
    ///
    /// - Parameter pages: What Wikipedia answered.
    /// - Returns: The view.
    private static func closer(_ pages: WikipediaEvidence) -> CloserEvidence {
        CloserEvidence(
            evidence: DescriptionEvidence(
                wikipedia: pages, wiktionary: WiktionaryDefinitions(of: [])))
    }

    /// Reads batches of answers.
    ///
    /// - Parameters:
    ///   - files: The batches' files.
    ///   - pages: What Wikipedia answered, which it adds to.
    /// - Throws: `PipelineError.unreadableFile` for a line that is no answer.
    private static func read(_ files: [URL], into pages: inout WikipediaEvidence)
        throws(PipelineError)
    {
        for file in files {
            try pages.read(FileManager.default.contents(atPath: file.path) ?? Data())
        }
    }

    /// Removes a step's files from the work folder.
    ///
    /// - Parameters:
    ///   - prefix: The start of their names.
    ///   - folder: The work folder.
    /// - Returns: Whether there were any.
    /// - Throws: `PipelineError.writeFailed` when one cannot be removed.
    private static func removeBatches(named prefix: String, in folder: URL) throws(PipelineError)
        -> Bool
    {
        let files = (try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []
        let batches = files.filter { $0.hasPrefix(prefix) }
        for file in batches {
            let url = folder.appendingPathComponent(file)
            do {
                try FileManager.default.removeItem(at: url)
            } catch {
                throw .writeFailed(path: url.path, reason: "\(error)")
            }
        }
        return !batches.isEmpty
    }

    /// Asks about titles, or goes on where the last run stopped, and writes the snapshot.
    ///
    /// - Parameter titles: The titles; those of an interrupted run are asked instead.
    /// - Returns: The snapshot's path from the repository's folder, and its SHA-256.
    /// - Throws: `PipelineError` when a request fails, the server refuses twice, an answer is not
    ///   the API's, or a file cannot be written.
    internal func crawl(_ titles: [String]) async throws(PipelineError)
        -> (path: String, sha256: String)
    {
        let snapshot = snapshot(marked: "")
        if snapshot.list(Self.titlesFile).isEmpty {
            try snapshot.save(titles, as: Self.titlesFile)
        }
        let leads = try await ask(
            snapshot.list(Self.titlesFile), as: Self.leadsPrefix, leadOnly: true, in: snapshot)
        var pages = WikipediaEvidence()
        try Self.read(leads, into: &pages)
        let meanings = try await ask(
            pages.pagesOfMeanings, as: Self.meaningsPrefix, leadOnly: false, in: snapshot)
        // The whole pages come last, so that a reader keeps them and not their first section.
        return try snapshot.finish(joining: leads + meanings)
    }

    /// Asks once more about the descriptions left open, or goes on where the last run stopped, and
    /// writes a snapshot of its own (D-449): the articles of their spellings and series whole, the
    /// pages of several meanings beside them, and the articles that the best lines of those pages
    /// name.
    ///
    /// - Parameters:
    ///   - open: The entries whose descriptions are left open.
    ///   - titles: The titles no snapshot answers yet, asked for with them.
    ///   - known: What the pinned snapshots answer.
    /// - Returns: The snapshot's path from the repository's folder, and its SHA-256.
    /// - Throws: `PipelineError`, as `crawl(_:)` does.
    internal func crawlCloser(
        _ open: [DescribedEntry], titles: [String], known: WikipediaEvidence
    ) async throws(PipelineError) -> (path: String, sha256: String) {
        let snapshot = snapshot(marked: PipelineConstants.closerSnapshotMark)
        var pages = known
        let beside = try await ask(
            titles + Self.closer(pages).meaningsTitles(for: open),
            as: Self.meaningsPrefix,
            leadOnly: false,
            in: snapshot
        )
        try Self.read(beside, into: &pages)
        let named = try await ask(
            Self.closer(pages).namedTitles(for: open),
            as: Self.namedPrefix,
            leadOnly: false,
            in: snapshot
        )
        let whole = try await ask(
            Self.closer(known).wholeTitles(for: open),
            as: Self.wholePrefix,
            leadOnly: false,
            in: snapshot
        )
        return try snapshot.finish(joining: beside + named + whole)
    }

    /// The next snapshot of this date: one is never replaced (D-155), so a later one of the same
    /// day and round has a number.
    ///
    /// - Parameter mark: What follows the date in its name.
    /// - Returns: The first that does not exist yet, which an interrupted run goes on with.
    private func snapshot(marked mark: String) -> CrawlSnapshot {
        var number = 1
        while true {
            let numbered = number == 1 ? mark : "\(mark)-\(number)"
            let snapshot = CrawlSnapshot(
                root: root,
                source: PipelineConstants.wikipediaEvidence.rawValue,
                name: PipelineConstants.evidenceSnapshotPrefix + date + numbered
                    + PipelineConstants.wikipediaSnapshotExtension,
                report: report
            )
            if !snapshot.exists {
                return snapshot
            }
            number += 1
        }
    }

    /// Asks about titles in batches, going on with those an interrupted run saved.
    ///
    /// The batches are named by number, so one saved for other titles would stand in for these:
    /// a chunk accepted or a dictionary built since changes what a step asks. Such batches are
    /// asked again (REQ-REV-8, D-455).
    ///
    /// - Parameters:
    ///   - titles: The titles.
    ///   - prefix: The start of the batches' file names.
    ///   - leadOnly: Whether the text before the first heading is enough: a sentence or two of it
    ///     is what the first round shows.
    ///   - snapshot: The snapshot they are for.
    /// - Returns: The batches' files.
    /// - Throws: `PipelineError` when a request fails, or an answer or the titles cannot be saved.
    private func ask(
        _ titles: [String], as prefix: String, leadOnly: Bool, in snapshot: CrawlSnapshot
    ) async throws(PipelineError) -> [URL] {
        let api = WikipediaAPI(
            transport: transport,
            pause: pause,
            work: snapshot.work,
            attempts: PipelineConstants.evidenceAttempts,
            spacing: PipelineConstants.evidenceSpacing,
            report: report
        )
        let list = prefix + Self.titlesFile
        if snapshot.list(list) != titles {
            if try Self.removeBatches(named: prefix, in: snapshot.work) {
                report("the interrupted run asked about other titles; its batches are asked again")
            }
            try snapshot.save(titles, as: list)
        }
        let section = leadOnly ? [("rvsection", "0")] : []
        return try await snapshot.batches(
            of: titles, size: PipelineConstants.evidenceTitles, prefix: prefix
        ) { batch throws(PipelineError) in
            try await api.lines(
                Self.common + section + [("titles", batch.joined(separator: "|"))])
        }
    }
}
