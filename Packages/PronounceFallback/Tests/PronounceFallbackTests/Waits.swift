import Synchronization

/// The durations a runner waited for, returning at once as though the time were up.
internal final class Waits: Sendable {
    /// The durations, in order.
    private let waits = Mutex<[Duration]>([])

    /// The durations, in order.
    internal var all: [Duration] { waits.withLock { $0 } }

    /// Makes an empty record.
    internal init() {
        // Nothing waited yet.
    }

    /// Records a wait.
    ///
    /// - Parameter duration: Its duration.
    internal func add(_ duration: Duration) {
        waits.withLock { $0.append(duration) }
    }

    /// Lets the record go.
    deinit {
        // Nothing to release.
    }
}
