import ArgumentParser
import Foundation
import PronounceKit

/// `fetch [source]`: downloads the sources into `data/raw/` and checks them (`05` §1).
///
/// `fetch evidence` asks Wikipedia about the descriptions the AI wrote (REQ-REV-8). Each other file
/// is checked against the manifest's SHA-256 (REQ-SRC-1, REQ-SEC-5). Wikipedia's
/// snapshot is crawled only with `--crawl`, since a crawl cannot be downloaded again (D-155), and
/// M1's archives of the two respelling sources are never downloaded (D-170). It
/// is the only command that uses the network (REQ-PIPE-1).
internal struct FetchCommand: AsyncParsableCommand {
    /// The command's name and summary.
    internal static let configuration = CommandConfiguration(
        commandName: "fetch",
        abstract: "Download the sources into data/raw/ and check them against the manifest."
    )

    /// The day the crawl is made, YYYY-MM-DD in UTC: the snapshot's date (D-155).
    private static var today: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(identifier: "UTC")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: Date())
    }

    /// The source to fetch; every source when absent.
    @Argument(
        help: """
            A source's code, as data/sources.json has it, or evidence, to ask Wikipedia about the \
            descriptions the AI wrote (about half an hour). Every source when absent.
            """)
    internal var source: String?

    /// Whether to crawl a new Wikipedia snapshot (D-155).
    @Flag(
        help: """
            Make a new snapshot: of wikipedia, about an hour, of openalex, whose 74 GB are \
            counted and not kept, or of wikidata_everyone.
            """)
    internal var crawl = false

    /// The repository's folder.
    @Option(help: "The repository's folder.")
    internal var root = "."

    /// Fetches through the network and prints what happened to each file.
    ///
    /// - Throws: `PipelineError` when the manifest, a download, or a file fails.
    internal func run() async throws {
        try await run(transport: URLSessionTransport(), pause: TaskPause(), date: Self.today)
    }

    /// Fetches through a transport and prints what happened to each file.
    ///
    /// - Parameters:
    ///   - transport: What downloads the files; tests give a stub.
    ///   - pause: What waits when a server asks to; tests give one that does not wait.
    ///   - date: The date of a new snapshot.
    /// - Throws: `PipelineError` when the manifest, a download, or a file fails, or when
    ///   a pinned snapshot is missing and its source is asked for by name.
    internal func run(transport: any Transport, pause: any Pause, date: String)
        async throws(PipelineError)
    {
        let folder = URL(fileURLWithPath: root)
        if crawl {
            if let table = try await nameTable(transport: transport, pause: pause, date: date) {
                print("wrote \(table.path), SHA-256 \(table.sha256). Pin it in the manifest.")
                return
            }
            guard source.map(SourceCode.init) == PipelineConstants.wikipedia else {
                throw .unknownSource(
                    code: source ?? "", known: [PipelineConstants.wikipedia.rawValue])
            }
            let crawler = WikipediaCrawler(
                transport: transport, pause: pause, root: folder, date: date
            ) { print($0) }
            let snapshot = try await crawler.crawl()
            print(
                "wrote \(snapshot.path), SHA-256 \(snapshot.sha256). Pin it in "
                    + "\(PipelineConstants.manifestPath) as the file of the source wikipedia, "
                    + "with its date as the version and the manifest's date (D-97, D-155).")
            return
        }
        if source == PipelineConstants.evidenceArgument {
            let runner = EvidenceFetchRunner(
                transport: transport, pause: pause, root: folder, date: date
            ) { print($0) }
            for line in try await runner.run() {
                print(line)
            }
            return
        }
        let manifest = try Manifest.read(root: folder)
        let chosen = try source.map { code throws(PipelineError) in [try manifest.source(code)] }
        let fetcher = Fetcher(transport: transport, root: folder)
        for each in chosen ?? manifest.sources {
            for outcome in try await fetcher.fetch(each) {
                print(outcome)
                if case .missingSnapshot(let path) = outcome, source != nil {
                    throw .missingInput(path)
                }
            }
        }
    }

    /// Makes a new table of names, when the source is one of the two that have such a table
    /// (D-494, D-496).
    ///
    /// - Parameters:
    ///   - transport: Does the network's work.
    ///   - pause: Waits between two requests.
    ///   - date: The date, for the file's name.
    /// - Returns: The table's path and hash, or nil for another source.
    /// - Throws: `PipelineError` when a download fails or a file cannot be read or written.
    private func nameTable(transport: any Transport, pause: any Pause, date: String)
        async throws(PipelineError) -> (path: String, sha256: String)?
    {
        let folder = URL(fileURLWithPath: root)
        switch source.map(SourceCode.init) {
        case PipelineConstants.wikidataEveryone:
            return try await WikidataPeopleCrawler(
                transport: transport, pause: pause, root: folder, date: date
            ) { print($0) }
            .crawl()

        case PipelineConstants.openAlex:
            return try await OpenAlexCrawler(
                transport: transport,
                root: folder,
                filesAtOnce: PipelineConstants.openAlexFilesAtOnce
            ) { print($0) }
            .crawl()

        default:
            return nil
        }
    }
}
