import Foundation

/// What downloads a file. `fetch` is the only command that uses the network (REQ-PIPE-1); tests
/// use a stub in its place.
internal protocol Transport: Sendable {
    /// Downloads one file to disk, so that a large file is never held whole in memory (D-139).
    ///
    /// - Parameters:
    ///   - url: Where it is.
    ///   - userAgent: The User-Agent to send, which names the tool (REQ-SRC-4).
    ///   - file: Where to write it; an existing file there is replaced.
    /// - Throws: `PipelineError.downloadFailed` when the download fails, and `.writeFailed` when
    ///   the file cannot be written.
    func download(from url: URL, userAgent: String, to file: URL) async throws(PipelineError)
}
