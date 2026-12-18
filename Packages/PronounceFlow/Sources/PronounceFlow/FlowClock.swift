/// The clock the screens wait and time on: the system's in the app, a test's own in tests, so
/// that no test waits on real time (REQ-DEV-5).
public struct FlowClock: Sendable {
    /// The system's clock, which keeps running while the device sleeps.
    public static var continuous: Self {
        Self(ContinuousClock())
    }

    /// Waits for a duration, or throws when the task is cancelled.
    private let sleeper: @Sendable (Duration) async throws -> Void

    /// Starts timing, and gives what reads the time since.
    private let starter: @Sendable () -> @Sendable () -> Duration

    /// Wraps a clock.
    ///
    /// - Parameter clock: The clock.
    public init<C: Clock<Duration>>(_ clock: C) {
        sleeper = { duration in
            try await clock.sleep(until: clock.now.advanced(by: duration), tolerance: nil)
        }
        starter = {
            let start = clock.now
            return { start.duration(to: clock.now) }
        }
    }

    /// Waits for a duration.
    ///
    /// - Parameter duration: How long.
    /// - Throws: `CancellationError` when the task is cancelled first.
    public func sleep(for duration: Duration) async throws {
        try await sleeper(duration)
    }

    /// Starts timing.
    ///
    /// - Returns: What reads the time since the start.
    @preconcurrency
    public func start() -> @Sendable () -> Duration {
        starter()
    }
}
