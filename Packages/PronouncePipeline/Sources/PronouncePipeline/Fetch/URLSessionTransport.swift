import Foundation

/// The real transport: one HTTPS request at a time through `URLSession`, written to disk as it
/// arrives (REQ-PIPE-1, D-139).
internal struct URLSessionTransport: Transport {
    /// The only status that counts as success.
    private static let okStatus = 200

    /// Downloads one file to disk.
    ///
    /// - Parameters:
    ///   - url: Where it is.
    ///   - userAgent: The User-Agent to send (REQ-SRC-4).
    ///   - file: Where to write it; an existing file there is replaced.
    /// - Throws: `PipelineError.downloadFailed` for a network error or a status other than 200,
    ///   and `.writeFailed` when the file cannot be moved into place.
    internal func download(from url: URL, userAgent: String, to file: URL)
        async throws(PipelineError)
    {
        var request = URLRequest(url: url)
        request.setValue(userAgent, forHTTPHeaderField: "User-Agent")
        let downloaded: URL
        let response: URLResponse
        do {
            (downloaded, response) = try await URLSession.shared.download(for: request)
        } catch {
            throw .downloadFailed(url: url.absoluteString, reason: error.localizedDescription)
        }
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard status == Self.okStatus else {
            try? FileManager.default.removeItem(at: downloaded)
            throw .downloadFailed(url: url.absoluteString, reason: "HTTP status \(status)")
        }
        try SafeFile.move(downloaded, to: file)
    }
}
