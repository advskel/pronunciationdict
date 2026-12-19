import Foundation
import Synchronization

/// A stand-in for the time of day that moves on one second each time it is read, so that every
/// time a test's model writes is a different whole second.
internal final class TickingTime: Sendable {
    /// The time before the first one given: December 18, 2026, 14:03:22 UTC.
    private static let start =
        ISO8601DateFormatter().date(from: "2026-12-18T14:03:22Z") ?? .distantPast

    /// How often the time was read.
    private let reads = Mutex(0)

    /// Makes a time that starts at the fixed moment.
    internal init() {
        // Nothing to set up: the count starts at zero.
    }

    /// The next time: one second after the last one given.
    ///
    /// - Returns: The time.
    internal func next() -> Date {
        let count = reads.withLock { reads in
            reads += 1
            return reads
        }
        return Self.start.addingTimeInterval(TimeInterval(count))
    }

    /// Lets the stand-in go when the test does.
    deinit {
        // Nothing to release.
    }
}
