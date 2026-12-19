import Testing

/// A wait for something another task does, which gives up instead of waiting for good, so that
/// a test whose rule broke fails and the gate does not stall (R3-27).
internal enum TestWait {
    /// How many seconds a wait goes on before it gives up.
    ///
    /// No passing test comes near it: what a test waits for takes a few turns, and nothing is
    /// slept. The clock only bounds a wait that would never end.
    private static let limitSeconds: Int64 = 20

    /// Waits, giving other tasks their turns, until a condition holds; gives up with an issue
    /// when the time limit of the test or this wait's own bound is reached.
    ///
    /// - Parameters:
    ///   - event: What is waited for, for the issue's text.
    ///   - condition: The condition, checked on the caller's actor.
    /// - Returns: Whether the condition held.
    @discardableResult
    internal static func until(_ event: String, _ condition: () -> Bool) async -> Bool {
        let clock = ContinuousClock()
        let deadline = clock.now.advanced(by: .seconds(limitSeconds))
        while !condition(), !Task.isCancelled, clock.now < deadline {
            await Task.yield()
        }
        guard condition() else {
            Issue.record("gave up waiting: \(event)")
            return false
        }
        return true
    }
}
