import ArgumentParser
import Foundation

/// `fetch [source]`: downloads the sources into `data/raw/` and checks them (`05` §1).
///
/// Each file is checked against the manifest's SHA-256 (REQ-SRC-1, REQ-SEC-5). It is the only
/// command that uses the network (REQ-PIPE-1).
internal struct FetchCommand: AsyncParsableCommand {
    /// The command's name and summary.
    internal static let configuration = CommandConfiguration(
        commandName: "fetch",
        abstract: "Download the sources into data/raw/ and check them against the manifest."
    )

    /// The source to fetch; every source when absent.
    @Argument(help: "A source's code, as data/sources.json has it. Every source when absent.")
    internal var source: String?

    /// The repository's folder.
    @Option(help: "The repository's folder.")
    internal var root = "."

    /// Fetches through the network and prints what happened to each file.
    ///
    /// - Throws: `PipelineError` when the manifest, a download, or a file fails.
    internal func run() async throws {
        try await run(transport: URLSessionTransport())
    }

    /// Fetches through a transport and prints what happened to each file.
    ///
    /// - Parameter transport: What downloads the files; tests give a stub.
    /// - Throws: `PipelineError` when the manifest, a download, or a file fails.
    internal func run(transport: any Transport) async throws(PipelineError) {
        let folder = URL(fileURLWithPath: root)
        let manifest = try Manifest.read(root: folder)
        let chosen = try source.map { code throws(PipelineError) in [try manifest.source(code)] }
        let fetcher = Fetcher(transport: transport, root: folder)
        for each in chosen ?? manifest.sources {
            for outcome in try await fetcher.fetch(each) {
                print(outcome)
            }
        }
    }
}
