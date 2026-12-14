import CryptoKit
import Foundation

/// Downloads a source's files into `data/raw/<source>/` and checks each against the manifest's
/// SHA-256 (`05` §1, REQ-SRC-1, REQ-SEC-5).
///
/// A file that already matches is not downloaded again. A download that does not match is never
/// saved. Nothing downloaded is ever run.
internal struct Fetcher {
    /// What downloads the files.
    internal let transport: any Transport

    /// The repository's folder.
    internal let root: URL

    /// The SHA-256 of some bytes, as 64 small hexadecimal digits.
    ///
    /// - Parameter data: The bytes.
    /// - Returns: The hash.
    internal static func sha256(of data: Data) -> String {
        SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }

    /// Fetches every file of one source.
    ///
    /// - Parameter source: The source.
    /// - Returns: What happened to each file, in the manifest's order.
    /// - Throws: `PipelineError.downloadFailed`, `.hashMismatch`, or `.writeFailed`; the files
    ///   before the failure stay in place.
    internal func fetch(_ source: ManifestSource) async throws(PipelineError) -> [FetchOutcome] {
        let folder = root.appendingPathComponent(PipelineConstants.rawFolder)
            .appendingPathComponent(source.code)
        var outcomes: [FetchOutcome] = []
        for file in source.files {
            let target = folder.appendingPathComponent(file.name)
            let path = "\(PipelineConstants.rawFolder)/\(source.code)/\(file.name)"
            if let existing = FileManager.default.contents(atPath: target.path),
                Self.sha256(of: existing) == file.sha256
            {
                outcomes.append(.skipped(path))
                continue
            }
            guard let url = URL(string: file.url) else {
                throw .downloadFailed(url: file.url, reason: "not a valid address")
            }
            let data = try await transport.data(from: url, userAgent: PipelineConstants.userAgent)
            let found = Self.sha256(of: data)
            guard found == file.sha256 else {
                throw .hashMismatch(file: path, expected: file.sha256, found: found)
            }
            try SafeFile.write(data, to: target)
            outcomes.append(.downloaded(path))
        }
        return outcomes
    }
}
