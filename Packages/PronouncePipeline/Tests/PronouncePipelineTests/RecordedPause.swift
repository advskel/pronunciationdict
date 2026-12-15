import Synchronization

@testable import PronouncePipeline

/// A pause that records each wait and does not wait, so no test waits (REQ-DEV-5).
internal final class RecordedPause: Pause {
    /// Each wait asked for, in seconds.
    private let waits = Mutex<[Int]>([])

    /// The waits asked for so far.
    internal var asked: [Int] {
        waits.withLock { $0 }
    }

    /// Records a wait.
    ///
    /// - Parameter seconds: How long it would have waited.
    internal func wait(seconds: Int) {
        waits.withLock { $0.append(seconds) }
    }

    /// Ends the pause's life.
    deinit {
        // Nothing to release.
    }
}
