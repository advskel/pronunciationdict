import Synchronization

/// What the stand-in for the model was asked, and what the run said.
internal final class DirectRunLog: Sendable {
    /// The lines of each call.
    private let asked = Mutex<[[String]]>([])

    /// The run's reports.
    private let said = Mutex<[String]>([])

    /// The pauses, in seconds.
    private let paused = Mutex<[Int]>([])

    /// The lines of each call.
    internal var calls: [[String]] { asked.withLock { $0 } }

    /// The pauses before a call was made again, in seconds.
    internal var pauses: [Int] { paused.withLock(\.self) }

    /// The run's reports.
    internal var reports: [String] { said.withLock(\.self) }

    /// The run's last report.
    internal var last: String { said.withLock { $0.last ?? "" } }

    /// Keeps a call.
    ///
    /// - Parameter lines: Its lines.
    /// - Returns: The number of calls so far.
    internal func add(call lines: [String]) -> Int {
        asked.withLock { calls in
            calls.append(lines)
            return calls.count
        }
    }

    /// Keeps a pause, without waiting.
    ///
    /// - Parameter seconds: How long it would be.
    internal func add(pause seconds: Int) {
        paused.withLock { $0.append(seconds) }
    }

    /// Keeps a report.
    ///
    /// - Parameter line: The report.
    internal func add(report line: String) {
        said.withLock { $0.append(line) }
    }

    /// Has nothing to clean up.
    deinit {
        // Nothing.
    }
}
