import Foundation

@testable import PronouncePipeline

/// A repository folder made for one test, with a manifest and files under `data/raw/`, removed
/// when the test ends.
internal final class TemporaryRoot {
    /// The folder.
    internal let url: URL

    /// Makes an empty folder.
    ///
    /// - Throws: An error when the folder cannot be made.
    internal init() throws {
        url = FileManager.default.temporaryDirectory
            .appendingPathComponent("pronounce-pipeline-tests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    }

    /// Writes a file.
    ///
    /// - Parameters:
    ///   - data: The bytes.
    ///   - path: The path from the folder.
    /// - Throws: An error when the file cannot be written.
    internal func write(_ data: Data, to path: String) throws {
        let file = url.appendingPathComponent(path)
        try FileManager.default.createDirectory(
            at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try data.write(to: file)
    }

    /// Reads a file as text.
    ///
    /// - Parameter path: The path from the folder.
    /// - Returns: The text, or nil when there is no such file.
    internal func text(_ path: String) -> String? {
        FileManager.default.contents(atPath: url.appendingPathComponent(path).path)
            .flatMap { String(bytes: $0, encoding: .utf8) }
    }

    /// Writes a manifest with one file for each source, in the order of their codes; a source
    /// whose file has no name lists none.
    ///
    /// - Parameter files: Each source's file name and bytes, by the source's code.
    /// - Throws: An error when the manifest cannot be written.
    internal func writeManifest(_ files: [String: (name: String, data: Data)]) throws {
        let sources = files.keys.sorted().map { code in
            let file = files[code] ?? ("", Data())
            let hash = Fetcher.sha256(of: file.data)
            // A source with no file name is kept in git and lists no file (D-117).
            let entry =
                file.name.isEmpty
                ? ""
                : #"{"name": "\#(file.name)", "url": "https://example.org/\#(file.name)", "#
                    + #""sha256": "\#(hash)"}"#
            return #"{"code": "\#(code)", "name": "\#(code)", "url": "https://example.org", "#
                + #""version": "1", "license": "MIT", "credit": "credit", "files": [\#(entry)]}"#
        }
        let manifest =
            #"{"date": "2026-12-13", "sources": ["# + sources.joined(separator: ",")
            + "]}"
        try write(Data(manifest.utf8), to: "data/sources.json")
    }

    /// Removes the folder.
    deinit {
        try? FileManager.default.removeItem(at: url)
    }
}
