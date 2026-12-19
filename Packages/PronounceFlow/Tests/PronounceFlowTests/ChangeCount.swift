import Synchronization

/// A count of the changes an observer was told of, safe to add to from any thread.
internal final class ChangeCount: Sendable {
    /// The count.
    private let value = Mutex(0)

    /// The number of changes so far.
    internal var count: Int { value.withLock { $0 } }

    /// Whether nothing was counted.
    internal var isEmpty: Bool { value.withLock { $0 < 1 } }

    /// Counts one more change.
    internal func add() {
        value.withLock { $0 += 1 }
    }

    /// Lets the count go.
    deinit {
        // Nothing to release.
    }
}
