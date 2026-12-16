import Foundation
import Synchronization

@testable import PronouncePipeline

/// A transport that gives its answers in order, whatever is asked, and records each address and
/// User-Agent, so a crawl is tested without the network (REQ-DEV-5).
internal final class ScriptedTransport: Transport {
    /// One scripted answer: bytes, or an error.
    internal enum Answer: Sendable {
        /// The answer's bytes.
        case body(String)

        /// The error the request throws.
        case failure(PipelineError)
    }

    /// What the transport has left to give and what it has been asked.
    private struct State {
        /// The answers not given yet.
        internal var answers: [Answer]

        /// The addresses asked so far.
        internal var asked: [URL] = []

        /// The User-Agent sent with each request so far.
        internal var userAgents: [String] = []
    }

    /// The answers not given yet, and the addresses and User-Agents asked so far.
    private let state: Mutex<State>

    /// The addresses asked so far.
    internal var asked: [URL] {
        state.withLock { $0.asked }
    }

    /// The User-Agent sent with each request so far (R2-37).
    internal var userAgents: [String] {
        state.withLock { $0.userAgents }
    }

    /// Makes a transport.
    ///
    /// - Parameter answers: The answers, in order.
    internal init(_ answers: [Answer]) {
        state = Mutex(State(answers: answers))
    }

    /// Gives the next answer.
    ///
    /// - Parameters:
    ///   - url: The address.
    ///   - userAgent: The User-Agent sent, which is recorded.
    ///   - file: Where to write the answer.
    /// - Throws: The scripted error, or `PipelineError.downloadFailed` when no answer is left.
    internal func download(from url: URL, userAgent: String, to file: URL)
        throws(PipelineError)
    {
        let answer = state.withLock { state -> Answer? in
            state.asked.append(url)
            state.userAgents.append(userAgent)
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
