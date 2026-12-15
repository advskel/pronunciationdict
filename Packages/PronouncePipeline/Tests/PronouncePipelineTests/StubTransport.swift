import Foundation
import Synchronization

@testable import PronouncePipeline

/// A transport that answers from a table and records each request, so no test uses the network
/// (REQ-DEV-5).
internal final class StubTransport: Transport {
    /// The answer for each address.
    private let answers: [String: Data]

    /// Each request made: the address and the User-Agent.
    private let requests = Mutex<[(url: String, userAgent: String)]>([])

    /// The requests made so far.
    internal var made: [(url: String, userAgent: String)] {
        requests.withLock { $0 }
    }

    /// Makes a stub.
    ///
    /// - Parameter answers: The answer for each address; any other address fails.
    internal init(answers: [String: Data]) {
        self.answers = answers
    }

    /// Answers one request from the table, writing the answer to the file.
    ///
    /// - Parameters:
    ///   - url: The address.
    ///   - userAgent: The User-Agent sent.
    ///   - file: Where to write it.
    /// - Throws: `PipelineError.downloadFailed` for an address the table lacks.
    internal func download(from url: URL, userAgent: String, to file: URL)
        throws(PipelineError)
    {
        requests.withLock { $0.append((url.absoluteString, userAgent)) }
        guard let data = answers[url.absoluteString] else {
            throw .downloadFailed(url: url.absoluteString, reason: "HTTP status 404")
        }
        try SafeFile.write(data, to: file)
    }

    /// Ends the stub's life.
    deinit {
        // Nothing to release.
    }
}
