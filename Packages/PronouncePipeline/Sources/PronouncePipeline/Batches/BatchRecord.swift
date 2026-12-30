import Foundation

/// A batch that was sent, or is about to be: what a later run needs to take its answers and not to
/// pay for them again (REQ-GEN-16).
internal struct BatchRecord: Codable, Equatable, Sendable {
    /// How far the server's clock may be behind this one's, in seconds.
    private static let clockSlack = 300.0

    /// The batch's ID, or nil before the server gave one.
    internal var batchID: String?

    /// The names of its calls.
    internal let keys: [String]

    /// The most that it is taken to cost, in dollars.
    internal let estimate: Double

    /// When it was sent.
    internal let sent: Date

    /// A time as the server writes it.
    ///
    /// - Parameter text: The text.
    /// - Returns: The time, or nil when it is written otherwise.
    private static func time(_ text: String) -> Date? {
        let whole = Date.ISO8601FormatStyle()
        return (try? whole.parse(text))
            ?? (try? Date.ISO8601FormatStyle(includingFractionalSeconds: true).parse(text))
    }

    /// Whether a batch that the server has may be this one, whose making had no answer.
    ///
    /// - Parameter state: The server's batch.
    /// - Returns: True when it is as large and no older; also when its time cannot be read, since
    ///   to pay twice is worse than to wait for another's batch.
    internal func mayBe(_ state: BatchState) -> Bool {
        state.requestCounts.all == keys.count
            && Self.time(state.createdAt).map { $0 >= sent - Self.clockSlack } ?? true
    }
}
