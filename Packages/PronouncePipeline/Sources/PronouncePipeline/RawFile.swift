import Foundation

/// Reads the one file of a manifest source from its folder under `data/raw/` (REQ-IMP-3).
///
/// The file must be the one the manifest pins: a file whose SHA-256 is not the manifest's is
/// refused, so `import` and `build` never read a stale or edited input (REQ-SRC-1, REQ-PIPE-2,
/// REQ-SEC-5).
internal enum RawFile {
    /// Finds a source's file and checks its hash, reading it in chunks (D-139).
    ///
    /// - Parameters:
    ///   - code: The source's manifest code.
    ///   - root: The repository's folder.
    ///   - manifest: The manifest.
    /// - Returns: The file's address and its path from the repository's folder.
    /// - Throws: `PipelineError.unknownSource` when the manifest lacks the source,
    ///   `.badManifest` when it lists no file, `.missingInput` when the file is missing, and
    ///   `.unreadableFile` when its SHA-256 is not the manifest's.
    internal static func checked(_ code: String, root: URL, manifest: Manifest)
        throws(PipelineError) -> (url: URL, path: String)
    {
        let source = try manifest.source(code)
        guard let file = source.files.first else {
            throw .badManifest("\(code) lists no file to read")
        }
        return try checked(file, of: code, root: root)
    }

    /// Finds one file of a source and checks its hash, reading it in chunks (D-139).
    ///
    /// - Parameters:
    ///   - file: The file, as the manifest lists it.
    ///   - code: The source's manifest code.
    ///   - root: The repository's folder.
    /// - Returns: The file's address and its path from the repository's folder.
    /// - Throws: `PipelineError.missingInput` when the file is missing, and `.unreadableFile` when
    ///   its SHA-256 is not the manifest's.
    internal static func checked(_ file: ManifestFile, of code: String, root: URL)
        throws(PipelineError) -> (url: URL, path: String)
    {
        let path = "\(PipelineConstants.rawFolder)/\(code)/\(file.name)"
        let url = root.appendingPathComponent(path)
        guard FileManager.default.fileExists(atPath: url.path) else {
            throw .missingInput(path)
        }
        // REQ-SRC-1, R1-34: the manifest's hash pins the input, here as in `fetch`.
        guard let found = FileHash.sha256(of: url) else {
            throw .missingInput(path)
        }
        guard found == file.sha256 else {
            throw .unreadableFile(
                file: path,
                reason:
                    "its SHA-256 is \(found), not the manifest's \(file.sha256). "
                    + "Run `pronounce-pipeline fetch \(code)` to download the pinned file.")
        }
        return (url, path)
    }

    /// Reads one of a source's files whole, after checking its hash.
    ///
    /// - Parameters:
    ///   - code: The source's manifest code.
    ///   - beginning: How the file's name begins, before its date.
    ///   - root: The repository's folder.
    ///   - manifest: The manifest.
    /// - Returns: The file's bytes and its path from the repository's folder.
    /// - Throws: As `checked(_:of:root:)` does, `PipelineError.unknownSource`, `.badManifest` when
    ///   the source lists no such file, and `.missingInput` when it cannot be read.
    internal static func read(_ code: String, beginning: String, root: URL, manifest: Manifest)
        throws(PipelineError) -> (bytes: Data, path: String)
    {
        let files = try manifest.source(code).files
        guard let file = files.first(where: { $0.name.hasPrefix(beginning + "-") }) else {
            throw .badManifest("\(code) lists no file \(beginning)")
        }
        let found = try checked(file, of: code, root: root)
        guard let data = FileManager.default.contents(atPath: found.url.path) else {
            throw .missingInput(found.path)
        }
        return (data, found.path)
    }

    /// Reads a source's file whole, after checking its hash.
    ///
    /// - Parameters:
    ///   - code: The source's manifest code.
    ///   - root: The repository's folder.
    ///   - manifest: The manifest.
    /// - Returns: The file's bytes and its path from the repository's folder.
    /// - Throws: As `checked(_:root:manifest:)` does, and `.missingInput` when it cannot be read.
    internal static func read(_ code: String, root: URL, manifest: Manifest)
        throws(PipelineError) -> (bytes: Data, path: String)
    {
        let file = try checked(code, root: root, manifest: manifest)
        guard let data = FileManager.default.contents(atPath: file.url.path) else {
            throw .missingInput(file.path)
        }
        return (data, file.path)
    }
}
