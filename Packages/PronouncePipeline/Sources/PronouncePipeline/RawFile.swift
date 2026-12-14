import Foundation

/// Reads the one file of a manifest source from its folder under `data/raw/` (REQ-IMP-3).
internal enum RawFile {
    /// Reads a source's file.
    ///
    /// - Parameters:
    ///   - code: The source's manifest code.
    ///   - root: The repository's folder.
    ///   - manifest: The manifest.
    /// - Returns: The file's bytes and its path from the repository's folder.
    /// - Throws: `PipelineError.unknownSource` when the manifest lacks the source,
    ///   `.badManifest` when it lists no file, and `.missingInput` when the file is missing.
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
        return (data, path)
    }
}
