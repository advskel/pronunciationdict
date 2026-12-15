import Foundation

/// Writes a file whole or not at all: beside its target first, then moved into place, so a
/// failure never leaves a partial file (REQ-PIPE-3).
internal enum SafeFile {
    /// Writes bytes to a file, making its folder if needed.
    ///
    /// - Parameters:
    ///   - data: The bytes.
    ///   - url: The file.
    /// - Throws: `PipelineError.writeFailed` when the folder or the file cannot be written.
    internal static func write(_ data: Data, to url: URL) throws(PipelineError) {
        do {
            try FileManager.default.createDirectory(
                at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try data.write(to: url, options: .atomic)
        } catch {
            throw .writeFailed(path: url.path, reason: error.localizedDescription)
        }
    }

    /// Moves a finished file into place, replacing what is there and making its folder if
    /// needed.
    ///
    /// - Parameters:
    ///   - source: The finished file.
    ///   - url: Where it goes.
    /// - Throws: `PipelineError.writeFailed` when it cannot be moved.
    internal static func move(_ source: URL, to url: URL) throws(PipelineError) {
        let manager = FileManager.default
        do {
            try manager.createDirectory(
                at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            if manager.fileExists(atPath: url.path) {
                _ = try manager.replaceItemAt(url, withItemAt: source)
            } else {
                try manager.moveItem(at: source, to: url)
            }
        } catch {
            throw .writeFailed(path: url.path, reason: error.localizedDescription)
        }
    }
}
