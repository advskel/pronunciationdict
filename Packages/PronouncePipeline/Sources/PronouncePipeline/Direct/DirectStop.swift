import Foundation
import Synchronization

/// How a run of direct calls is told to stop: once to start nothing new, twice to end the calls
/// under way (REQ-GEN-12, D-519).
internal final class DirectStop: Sendable {
    /// What has been asked of the run.
    private struct State: Sendable {
        /// Whether nothing new may start.
        var isStopping = false

        /// The signals so far.
        var interrupts = 0

        /// What ends each call under way.
        var calls: [UUID: @Sendable () -> Void] = [:]
    }

    /// What has been asked, shared by the run, its calls, and the signals.
    private let state = Mutex(State())

    /// Whether no chunk may start and no failed call is made again.
    internal var isStopping: Bool { state.withLock(\.isStopping) }

    /// Whether a signal asked for the stop.
    internal var isInterrupted: Bool { state.withLock { $0.interrupts > 0 } }

    /// Whether the calls under way are to end too.
    internal var isEnding: Bool { state.withLock { $0.interrupts > 1 } }

    /// Lets nothing new start, as when the run itself stops.
    internal func stop() {
        state.withLock { $0.isStopping = true }
    }

    /// Takes a signal: the first stops the run, the second ends its calls.
    ///
    /// - Returns: What happens now.
    internal func interrupt() -> String {
        let (isFirst, ends) = state.withLock { state in
            state.isStopping = true
            state.interrupts += 1
            return (state.interrupts == 1, Array(state.calls.values))
        }
        if isFirst {
            return "stopping: no new chunk starts, and the answers of the \(ends.count) calls "
                + "under way are waited for and kept; a second signal ends those calls"
        }
        for end in ends {
            end()
        }
        return "stopping: the calls under way are ended"
    }

    /// Keeps what ends a call, and uses it at once when the calls are already to end.
    ///
    /// - Parameters:
    ///   - call: The call.
    ///   - end: What ends it.
    internal func add(_ call: UUID, end: @escaping @Sendable () -> Void) {
        let isLate = state.withLock { state in
            state.calls[call] = end
            return state.interrupts > 1
        }
        if isLate {
            end()
        }
    }

    /// Forgets a call that has ended.
    ///
    /// - Parameter call: The call.
    internal func remove(_ call: UUID) {
        state.withLock { $0.calls[call] = nil }
    }

    /// Waits before a call is made again, a second at a time, so that a stop cuts the wait short.
    ///
    /// - Parameters:
    ///   - seconds: How long.
    ///   - sleep: Waits; the tests' stand-in does not.
    internal func pause(
        _ seconds: Int,
        sleep: @Sendable (Duration) async -> Void
    ) async {
        for _ in 0..<seconds where !isStopping {
            await sleep(.seconds(1))
        }
    }

    /// Has nothing to clean up.
    deinit {
        // Nothing.
    }
}
