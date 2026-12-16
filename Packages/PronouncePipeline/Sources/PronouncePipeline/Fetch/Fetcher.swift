import CryptoKit
import Foundation
import PronounceKit

/// Downloads a source's files into `data/raw/<source>/` and checks each against the manifest's
/// SHA-256 (`05` §1, REQ-SRC-1, REQ-SEC-5).
///
/// A file that already matches is not downloaded again. A download that does not match is never
/// saved. Nothing downloaded is ever run. Files are written to disk as they arrive and hashed in
/// chunks, so a file of gigabytes is never held whole in memory (D-139).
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
            if FileHash.sha256(of: target) == file.sha256 {
                outcomes.append(.skipped(path))
                continue
            }
            if PipelineConstants.snapshotSources.contains(SourceCode(rawValue: source.code)) {
                // D-155, D-170: a snapshot cannot be downloaded again; only Wikipedia's
                // `--crawl` makes a new one.
                outcomes.append(.missingSnapshot(path))
                continue
            }
            guard let url = URL(string: file.url) else {
                throw .downloadFailed(url: file.url, reason: "not a valid address")
            }
            let partial = folder.appendingPathComponent(".\(file.name).part")
            defer {
                try? FileManager.default.removeItem(at: partial)
            }
            do {
                try FileManager.default.createDirectory(
                    at: folder, withIntermediateDirectories: true)
            } catch {
                throw .writeFailed(path: folder.path, reason: error.localizedDescription)
            }
            try await transport.download(
                from: url, userAgent: PipelineConstants.userAgent, to: partial)
            let found = FileHash.sha256(of: partial) ?? ""
            guard found == file.sha256 else {
                throw .hashMismatch(file: path, expected: file.sha256, found: found)
            }
            try SafeFile.move(partial, to: target)
            outcomes.append(.downloaded(path))
        }
        return outcomes
    }
}
