import Foundation

/// Reads the one file of a manifest source from its folder under `data/raw/` (REQ-IMP-3).
///
/// The file must be the one the manifest pins: a file whose SHA-256 is not the manifest's is
/// refused, so `import` and `build` never read a stale or edited input (REQ-SRC-1, REQ-PIPE-2,
/// REQ-SEC-5).
internal enum RawFile {
    /// Reads a source's file.
    ///
    /// - Parameters:
    ///   - code: The source's manifest code.
    ///   - root: The repository's folder.
    ///   - manifest: The manifest.
    /// - Returns: The file's bytes and its path from the repository's folder.
    /// - Throws: `PipelineError.unknownSource` when the manifest lacks the source,
    ///   `.badManifest` when it lists no file, `.missingInput` when the file is missing, and
    ///   `.unreadableFile` when its SHA-256 is not the manifest's.
    internal static func read(_ code: String, root: URL, manifest: Manifest)
        throws(PipelineError) -> (bytes: Data, path: String)
    {
        let source = try manifest.source(code)
        guard let file = source.files.first else {
            throw .badManifest("\(code) lists no file to read")
        }
        let path = "\(PipelineConstants.rawFolder)/\(code)/\(file.name)"
        guard
            let data = FileManager.default.contents(atPath: root.appendingPathComponent(path).path)
        else {
            throw .missingInput(path)
        }
        // REQ-SRC-1, R1-34: the manifest's hash pins the input, here as in `fetch`.
        let found = Fetcher.sha256(of: data)
        guard found == file.sha256 else {
            throw .unreadableFile(
                file: path,
                reason:
                    "its SHA-256 is \(found), not the manifest's \(file.sha256). "
                    + "Run `pronounce-pipeline fetch \(code)` to download the pinned file.")
        }
        return (data, path)
    }
}
