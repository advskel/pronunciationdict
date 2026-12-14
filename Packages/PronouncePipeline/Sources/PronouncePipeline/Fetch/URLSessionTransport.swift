import Foundation

/// The real transport: one HTTPS request at a time through `URLSession` (REQ-PIPE-1).
internal struct URLSessionTransport: Transport {
    /// The only status that counts as success.
    private static let okStatus = 200

    /// Downloads one file.
    ///
    /// - Parameters:
    ///   - url: Where it is.
    ///   - userAgent: The User-Agent to send (REQ-SRC-4).
    /// - Returns: The file's bytes.
    /// - Throws: `PipelineError.downloadFailed` for a network error or a status other than 200.
    internal func data(from url: URL, userAgent: String) async throws(PipelineError) -> Data {
        var request = URLRequest(url: url)
        request.setValue(userAgent, forHTTPHeaderField: "User-Agent")
        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await URLSession.shared.data(for: request)
        } catch {
            throw .downloadFailed(url: url.absoluteString, reason: error.localizedDescription)
        }
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard status == Self.okStatus else {
            throw .downloadFailed(url: url.absoluteString, reason: "HTTP status \(status)")
        }
        return data
    }
}
