import Foundation

/// The real transport: one HTTPS request at a time through `URLSession`, written to disk as it
/// arrives (REQ-PIPE-1, D-139).
internal struct URLSessionTransport: Transport {
    /// The only status that counts as success.
    private static let okStatus = 200

    /// The status for too many requests.
    private static let tooManyRequestsStatus = 429

    /// The status for a service that is unavailable.
    private static let unavailableStatus = 503

    /// The statuses with which a server asks a client to wait: too many requests, and
    /// unavailable (D-155).
    private static let busyStatuses: Set<Int> = [tooManyRequestsStatus, unavailableStatus]

    /// The encoding asked for: Wikimedia's API etiquette asks a crawler to accept gzip (D-154,
    /// R2-37). `URLSession` decodes the body before it is written.
    private static let acceptedEncoding = "gzip"

    /// The request for a file: a GET with the User-Agent (REQ-SRC-4) and gzip accepted (R2-37).
    ///
    /// - Parameters:
    ///   - url: Where the file is.
    ///   - userAgent: The User-Agent to send.
    /// - Returns: The request.
    internal static func request(for url: URL, userAgent: String) -> URLRequest {
        var request = URLRequest(url: url)
        request.setValue(userAgent, forHTTPHeaderField: "User-Agent")
        request.setValue(acceptedEncoding, forHTTPHeaderField: "Accept-Encoding")
        return request
    }

    /// Downloads one file to disk.
    ///
    /// - Parameters:
    ///   - url: Where it is.
    ///   - userAgent: The User-Agent to send (REQ-SRC-4).
    ///   - file: Where to write it; an existing file there is replaced.
    /// - Throws: `PipelineError.serverBusy` for a status asking to wait, `.downloadFailed` for a
    ///   network error or another status other than 200, and `.writeFailed` when the file cannot
    ///   be moved into place.
    internal func download(from url: URL, userAgent: String, to file: URL)
        async throws(PipelineError)
    {
        let request = Self.request(for: url, userAgent: userAgent)
        let downloaded: URL
        let response: URLResponse
        do {
            (downloaded, response) = try await URLSession.shared.download(for: request)
        } catch {
            throw .downloadFailed(url: url.absoluteString, reason: error.localizedDescription)
        }
        let http = response as? HTTPURLResponse
        let status = http?.statusCode ?? 0
        if Self.busyStatuses.contains(status) {
            try? FileManager.default.removeItem(at: downloaded)
            let retryAfter = http?.value(forHTTPHeaderField: "Retry-After").flatMap { Int($0) }
            throw .serverBusy(url: url.absoluteString, retryAfter: retryAfter)
        }
        guard status == Self.okStatus else {
            try? FileManager.default.removeItem(at: downloaded)
            throw .downloadFailed(url: url.absoluteString, reason: "HTTP status \(status)")
        }
        try SafeFile.move(downloaded, to: file)
    }
}
