import Foundation
import Synchronization

@testable import PronouncePipeline

/// A transport that gives its answers in order, whatever is asked, and records each address, so
/// a crawl is tested without the network (REQ-DEV-5).
internal final class ScriptedTransport: Transport {
    /// One scripted answer: bytes, or an error.
    internal enum Answer: Sendable {
        /// The answer's bytes.
        case body(String)

        /// The error the request throws.
        case failure(PipelineError)
    }

    /// The answers not given yet, and the addresses asked so far.
    private let state: Mutex<(answers: [Answer], asked: [URL])>

    /// The addresses asked so far.
    internal var asked: [URL] {
        state.withLock { $0.asked }
    }

    /// Makes a transport.
    ///
    /// - Parameter answers: The answers, in order.
    internal init(_ answers: [Answer]) {
        state = Mutex((answers, []))
    }

    /// Gives the next answer.
    ///
    /// - Parameters:
    ///   - url: The address.
    ///   - userAgent: The User-Agent sent, which the script does not look at.
    ///   - file: Where to write the answer.
    /// - Throws: The scripted error, or `PipelineError.downloadFailed` when no answer is left.
    internal func download(from url: URL, userAgent: String, to file: URL)
        throws(PipelineError)
    {
        // The answers come in order whatever is sent, so the User-Agent is not looked at.
        _ = userAgent
        let answer = state.withLock { state -> Answer? in
            state.asked.append(url)
            return state.answers.isEmpty ? nil : state.answers.removeFirst()
        }
        switch answer {
        case .body(let text):
            try SafeFile.write(Data(text.utf8), to: file)

        case .failure(let error):
            throw error

        case nil:
            throw .downloadFailed(url: url.absoluteString, reason: "no answer left")
        }
    }

    /// Ends the transport's life.
    deinit {
        // Nothing to release.
    }
}
