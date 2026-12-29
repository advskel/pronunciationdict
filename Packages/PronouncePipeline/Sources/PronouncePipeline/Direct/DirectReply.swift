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
                let written = text.split(whereSeparator: \.isNewline)
                lines = written.map(String.init)
                    .filter { !$0.allSatisfy(\.isWhitespace) && !$0.hasPrefix(Self.fence) }
            }
        }
    }
}
