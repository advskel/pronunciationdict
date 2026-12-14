import Foundation

/// What downloads a file. `fetch` is the only command that uses the network (REQ-PIPE-1); tests
/// use a stub in its place.
internal protocol Transport: Sendable {
    /// Downloads one file.
    ///
    /// - Parameters:
    ///   - url: Where it is.
    ///   - userAgent: The User-Agent to send, which names the tool (REQ-SRC-4).
    /// - Returns: The file's bytes.
    /// - Throws: `PipelineError.downloadFailed` when the download fails.
    func data(from url: URL, userAgent: String) async throws(PipelineError) -> Data
}
