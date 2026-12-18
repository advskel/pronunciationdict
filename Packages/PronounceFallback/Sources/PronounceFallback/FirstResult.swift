import Synchronization

/// The first of two results to arrive, handed to one waiting continuation: an engine's answer
/// or the end of its time limit (P-FB-2).
internal final class FirstResult<Value: Sendable>: Sendable {
    /// The race's state.
    private struct State {
        /// The continuation waiting for the first result.
        var continuation: CheckedContinuation<Value, Never>?

        /// What to do once the first result is handed over.
        var action: (@Sendable () -> Void)?

        /// Whether a result has been handed over.
        var isFinished = false
    }

    /// The race's state.
    private let state = Mutex(State())

    /// Makes the race.
    internal init() {
        // Nothing to set until `start`.
    }

    /// Sets the continuation that waits for the first result.
    ///
    /// - Parameter continuation: The continuation.
    internal func start(_ continuation: CheckedContinuation<Value, Never>) {
        state.withLock { $0.continuation = continuation }
    }

    /// Sets what to do once the first result is handed over, such as stopping a timer; done at
    /// once when it already is.
    ///
    /// - Parameter action: The action.
    internal func onFinish(_ action: @escaping @Sendable () -> Void) {
        let isFinished = state.withLock { state in
            if !state.isFinished {
                state.action = action
            }
            return state.isFinished
        }
        if isFinished {
            action()
        }
    }

    /// Hands a result to the continuation, if it is the first.
    ///
    /// - Parameter value: The result.
    internal func finish(with value: Value) {
        let taken: State? = state.withLock { state in
            guard !state.isFinished else {
                return nil
            }
            let taken = state
            state = State(isFinished: true)
            return taken
        }
        taken?.continuation?.resume(returning: value)
        taken?.action?()
    }

    /// Lets the race go.
    deinit {
        // Nothing to release.
    }
}
