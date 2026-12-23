import Foundation
import Testing

@testable import PronouncePipeline

/// Tests of the snapshots `fetch` never downloads (D-155, D-170).
internal struct FetcherSnapshotTests {
    @Test(arguments: ["sayhow", "voa", "wikipedia", "wikipedia_evidence"])
    internal func `D-170 a snapshot is never downloaded`(_ code: String) async throws {
        let root = try TemporaryRoot()
        let stub = StubTransport(answers: ["https://example.org/s": Data("page".utf8)])
        let file = ManifestFile(
            name: "\(code).tar.gz",
            url: "https://example.org/s",
            sha256: String(repeating: "0", count: 64)
        )
        let source = ManifestSource(
            code: code,
            name: "S",
            url: "u",
            version: "v",
            license: "l",
            credit: "c",
            files: [file]
        )
        let outcomes = try await Fetcher(transport: stub, root: root.url).fetch(source)
        #expect(outcomes == [.missingSnapshot("data/raw/\(code)/\(code).tar.gz")])
        #expect(stub.made.isEmpty)
        #expect(outcomes[0].description.contains("restore it from iCloud Drive"))
    }
}
