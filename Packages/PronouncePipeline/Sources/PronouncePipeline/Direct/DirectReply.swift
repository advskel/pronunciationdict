import Foundation

/// What one direct call gives: the answer lines, and how much of the week's limit is used
/// (REQ-GEN-12, D-502).
internal struct DirectReply: Equatable, Sendable {
    /// What opens and closes a block of code, which a model may put around its lines.
    private static let fence = "```"

    /// The answer lines; none when the call failed.
    internal var lines: [String] = []

    /// The used share of the week's limit, from 0 to 1, if the call said it.
    internal var usedShare: Double?

    /// Whether the call was refused since a limit is reached.
    internal var isAtLimit = false

    /// Whether the call gave a text.
    internal var isComplete = false

    /// Why the call gave no text, if it did not.
    internal var failure: String?

    /// Whether a filter of the model's refused the question, as it would again (REQ-GEN-16).
    internal var isRefused = false

    /// Why no further call can be made, in place of "the limit is reached" (REQ-GEN-16).
    internal var haltReason: String?

    /// A whole reply.
    ///
    /// - Parameter text: The model's text.
    internal init(text: String) {
        isComplete = true
        lines = Self.lines(of: text)
    }

    /// The reply of a call that failed.
    ///
    /// - Parameter failure: Why.
    internal init(failure: String) {
        self.failure = failure
    }

    /// The reply when no further call can be made.
    ///
    /// - Parameter haltReason: Why.
    internal init(haltReason: String) {
        self.haltReason = haltReason
        isAtLimit = true
    }

    /// Reads what `claude` prints, one event a line.
    ///
    /// - Parameter output: The output, as `stream-json`.
    internal init(output: String) {
        let decoder = JSONDecoder()
        for line in output.split(whereSeparator: \.isNewline) {
            guard let event = try? decoder.decode(DirectEvent.self, from: Data(line.utf8)) else {
                continue
            }
            usedShare = event.limit?.usedShare ?? usedShare
            isAtLimit = isAtLimit || event.limit?.isReached == true
            failure = event.failure ?? failure
            if let text = event.text {
                isComplete = true
                lines = Self.lines(of: text)
            }
        }
    }

    /// The answer lines of a model's text.
    ///
    /// - Parameter text: The text.
    /// - Returns: Its lines, without empty ones and those around a block of code.
    private static func lines(of text: String) -> [String] {
        let written = text.split(whereSeparator: \.isNewline)
        return written.map(String.init)
            .filter { !$0.allSatisfy(\.isWhitespace) && !$0.hasPrefix(fence) }
    }
}
