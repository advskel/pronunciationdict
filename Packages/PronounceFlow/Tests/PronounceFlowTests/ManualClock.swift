import Synchronization

/// A clock that moves only when a test moves it, so that the pause of P-SRCH-1 is tested
/// without waiting (REQ-DEV-5).
internal final class ManualClock: Clock, Sendable {
    /// A moment of the clock: the time since it started.
    internal struct Instant: InstantProtocol {
        /// The time since the clock started.
        internal let offset: Duration

        /// Whether one moment comes before another.
        ///
        /// - Parameters:
        ///   - lhs: A moment.
        ///   - rhs: Another.
        /// - Returns: True when `lhs` is earlier.
        internal static func < (lhs: Self, rhs: Self) -> Bool {
            lhs.offset < rhs.offset
        }

        /// The moment a duration later.
        ///
        /// - Parameter duration: The duration.
        /// - Returns: The moment.
        internal func advanced(by duration: Duration) -> Self {
            Self(offset: offset + duration)
        }

        /// The time from this moment to another.
        ///
        /// - Parameter other: The other moment.
        /// - Returns: The duration.
        internal func duration(to other: Self) -> Duration {
            other.offset - offset
        }
    }

    /// A task waiting for a moment.
    private struct Sleeper {
        /// Its number.
        let number: Int

        /// The moment it waits for.
        let deadline: Instant

        /// What wakes it.
        let continuation: CheckedContinuation<Void, any Error>
    }

    /// The clock's state.
    private struct State {
        /// The time now.
        var now = Instant(offset: .zero)

        /// The tasks waiting.
        var sleepers: [Sleeper] = []

        /// The number the next sleeper gets.
        var nextNumber = 0
    }

    /// The state, behind a lock.
    private let state = Mutex(State())

    /// The time now.
    internal var now: Instant {
        state.withLock { $0.now }
    }

    /// The clock's smallest step.
    internal var minimumResolution: Duration {
        .zero
    }

    /// How many tasks are waiting.
    internal var sleeperCount: Int {
        state.withLock { $0.sleepers.count }
    }

    /// Waits until a moment, or throws when the task is cancelled first.
    ///
    /// - Parameters:
    ///   - deadline: The moment.
    ///   - tolerance: Not used: the clock is exact.
    /// - Throws: `CancellationError` when the task is cancelled.
    internal func sleep(until deadline: Instant, tolerance: Duration?) async throws {
        _ = tolerance
        let number = state.withLock { state in
            state.nextNumber += 1
            return state.nextNumber
        }
        try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { continuation in
                let wake: Bool = state.withLock { state in
                    if Task.isCancelled || deadline <= state.now {
                        return true
                    }
                    state.sleepers.append(
                        Sleeper(number: number, deadline: deadline, continuation: continuation))
                    return false
                }
                if wake {
                    if Task.isCancelled {
                        continuation.resume(throwing: CancellationError())
                    } else {
                        continuation.resume()
                    }
                }
            }
        } onCancel: {
            let sleeper = state.withLock { state in
                state.sleepers.firstIndex { $0.number == number }.map { place in
                    state.sleepers.remove(at: place)
                }
            }
            sleeper?.continuation.resume(throwing: CancellationError())
        }
    }

    /// Moves the clock on, and wakes the tasks whose moment has come.
    ///
    /// - Parameter duration: How far.
    internal func advance(by duration: Duration) {
        let woken = state.withLock { state in
            state.now = state.now.advanced(by: duration)
            let moment = state.now
            let due = state.sleepers.filter { $0.deadline <= moment }
            state.sleepers.removeAll { $0.deadline <= moment }
            return due
        }
        for sleeper in woken {
            sleeper.continuation.resume()
        }
    }

    /// Waits until a task is waiting on the clock, giving up with an issue after a bound, so
    /// that a test whose rule broke fails instead of waiting for good (R3-27).
    internal func waitForSleeper() async {
        await TestWait.until("a task waits on the clock") { sleeperCount > 0 }
    }

    /// Lets the clock go when the test does.
    deinit {
        // Nothing to release: a sleeper still waiting belongs to a test that has ended.
    }
}
