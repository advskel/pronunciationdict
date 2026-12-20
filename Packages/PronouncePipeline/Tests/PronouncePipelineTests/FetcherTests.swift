import Foundation
import Testing

@testable import PronouncePipeline

/// Tests of `fetch` against a stub transport: a match, a mismatch, a skip (REQ-PIPE-1, REQ-SRC-4,
/// REQ-SEC-5).
internal struct FetcherTests {
    /// The bytes the stub serves.
    private static let body = Data("lead L EH1 D\n".utf8)

    /// A source with one file, whose hash is that of `body` unless told otherwise.
    ///
    /// - Parameter hash: The file's hash in the manifest.
    /// - Returns: The source.
    private static func source(hash: String = Fetcher.sha256(of: body)) -> ManifestSource {
        let file = ManifestFile(name: "cmudict.dict", url: "https://example.org/c", sha256: hash)
        return ManifestSource(
            code: "cmudict",
            name: "C",
            url: "u",
            version: "v",
            license: "l",
            credit: "c",
            files: [file]
        )
    }

    @Test
    internal func `REQ-SEC-5 a download that matches the manifest is saved`() async throws {
        let root = try TemporaryRoot()
        let stub = StubTransport(answers: ["https://example.org/c": Self.body])
        let outcomes = try await Fetcher(transport: stub, root: root.url).fetch(Self.source())
        #expect(outcomes == [.downloaded("data/raw/cmudict/cmudict.dict")])
        #expect(root.text("data/raw/cmudict/cmudict.dict") == "lead L EH1 D\n")
        #expect(outcomes[0].description == "downloaded data/raw/cmudict/cmudict.dict")
    }

    @Test
    internal func `REQ-SRC-4 each request names the tool`() async throws {
        let root = try TemporaryRoot()
        let stub = StubTransport(answers: ["https://example.org/c": Self.body])
        _ = try await Fetcher(transport: stub, root: root.url).fetch(Self.source())
        #expect(stub.made.map(\.userAgent) == [PipelineConstants.userAgent])
        #expect(PipelineConstants.userAgent.hasPrefix("pronounce-pipeline"))
        // D-154: the contact is the owner's GitHub no-reply address.
        #expect(PipelineConstants.userAgent.contains("@users.noreply.github.com)"))
        // D-210: once public, also the repository's URL.
        #expect(
            PipelineConstants.userAgent.contains("+https://github.com/advskel/pronunciationdict;"))
    }

    @Test
    internal func `REQ-SEC-5 a download that does not match is refused and not saved`() async throws
    {
        let root = try TemporaryRoot()
        let stub = StubTransport(answers: ["https://example.org/c": Self.body])
        let expected = String(repeating: "0", count: 64)
        let found = Fetcher.sha256(of: Self.body)
        let path = "data/raw/cmudict/cmudict.dict"
        let error = PipelineError.hashMismatch(file: path, expected: expected, found: found)
        await #expect(throws: error) {
            try await Fetcher(transport: stub, root: root.url).fetch(Self.source(hash: expected))
        }
        #expect(root.text("data/raw/cmudict/cmudict.dict") == nil)
    }

    @Test
    internal func `REQ-SEC-5 a file that already matches is skipped without a request`()
        async throws
    {
        let root = try TemporaryRoot()
        try root.write(Self.body, to: "data/raw/cmudict/cmudict.dict")
        let stub = StubTransport(answers: [:])
        let outcomes = try await Fetcher(transport: stub, root: root.url).fetch(Self.source())
        #expect(outcomes == [.skipped("data/raw/cmudict/cmudict.dict")])
        #expect(stub.made.isEmpty)
        #expect(outcomes[0].description.hasSuffix("already matches; skipped"))
    }

    @Test
    internal func `REQ-SEC-5 a stale file is downloaded again`() async throws {
        let root = try TemporaryRoot()
        try root.write(Data("old".utf8), to: "data/raw/cmudict/cmudict.dict")
        let stub = StubTransport(answers: ["https://example.org/c": Self.body])
        let outcomes = try await Fetcher(transport: stub, root: root.url).fetch(Self.source())
        #expect(outcomes == [.downloaded("data/raw/cmudict/cmudict.dict")])
    }

    @Test
    internal func `REQ-PIPE-3 a failed download fails with its reason`() async throws {
        let root = try TemporaryRoot()
        let stub = StubTransport(answers: [:])
        await #expect(
            throws: PipelineError.downloadFailed(
                url: "https://example.org/c", reason: "HTTP status 404")
        ) {
            try await Fetcher(transport: stub, root: root.url).fetch(Self.source())
        }
    }

    @Test
    internal func `REQ-SEC-5 the hash is SHA-256 in small hexadecimal digits`() {
        #expect(
            Fetcher.sha256(of: Data("abc".utf8))
                == "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad")
    }
}
