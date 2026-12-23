/// The plain-letter respelling of a pronunciation, such as PEE-buh-dee, and which of its letters
/// have a line under them (REQ-RSP-5, D-443).
///
/// Only `RespellingConverter` makes one (REQ-RSP-6).
public struct Respelling: Sendable, Hashable {
    /// The respelling from its first letter to its last, a new run wherever the line under the
    /// letters starts or ends.
    public let runs: [RespellingRun]

    /// The letters alone, as copied text and VoiceOver have them: THUH for *the* (D-443).
    public var text: String {
        runs.map(\.letters).joined()
    }

    /// Makes a respelling, joining neighboring runs that are drawn the same way.
    ///
    /// - Parameter runs: The letters, in order.
    internal init(joining runs: [RespellingRun]) {
        self.runs = runs.reduce(into: []) { joined, run in
            if let last = joined.last, last.isUnderlined == run.isUnderlined {
                joined[joined.count - 1] = RespellingRun(
                    last.letters + run.letters, isUnderlined: run.isUnderlined)
            } else {
                joined.append(run)
            }
        }
    }
}
