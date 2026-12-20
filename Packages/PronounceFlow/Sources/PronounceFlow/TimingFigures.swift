import Foundation

/// The figures of a group of times: the 50th, 95th, and 99th percentiles and the worst
/// (P-DEV-3, P-DEV-4, REQ-UI-32).
public struct TimingFigures: Sendable, Equatable {
    /// A hundred, for percentiles.
    private static let hundred = 100

    /// The 50th percentile's share.
    private static let median = 50

    /// The 95th percentile's share, P-DEV-3's.
    private static let high = 95

    /// The 99th percentile's share.
    private static let highest = 99

    /// Milliseconds in a second.
    private static let millisecondsPerSecond = 1e3

    /// Attoseconds in a millisecond.
    private static let attosecondsPerMillisecond = 1e15

    /// The number of times.
    public let count: Int

    /// The 50th percentile, or nil with no times.
    public let p50: Duration?

    /// The 95th percentile, or nil with no times.
    public let p95: Duration?

    /// The 99th percentile, or nil with no times.
    public let p99: Duration?

    /// The longest time, or nil with no times.
    public let worst: Duration?

    /// The figures, in the report's words, such as "p50 1.20 ms, p95 3.40 ms, p99 5.00 ms,
    /// worst 7.10 ms, n 812".
    public var line: String {
        guard let p50, let p95, let p99, let worst else {
            return "n 0"
        }
        let parts = [("p50", p50), ("p95", p95), ("p99", p99), ("worst", worst)].map { entry in
            "\(entry.0) \(Self.milliseconds(entry.1))"
        }
        return (parts + ["n \(count)"]).joined(separator: ", ")
    }

    /// Works out the figures of some times; the percentile of a share is the time at that share
    /// of the sorted times, as the Mac's benchmark has always counted it.
    ///
    /// - Parameter times: The times, in any order.
    public init(times: [Duration]) {
        let sorted = times.sorted()
        count = sorted.count
        func percentile(_ percent: Int) -> Duration? {
            guard !sorted.isEmpty else {
                return nil
            }
            return sorted[min(sorted.count - 1, sorted.count * percent / Self.hundred)]
        }
        p50 = percentile(Self.median)
        p95 = percentile(Self.high)
        p99 = percentile(Self.highest)
        worst = sorted.last
    }

    /// A duration in milliseconds, to two places.
    ///
    /// - Parameter duration: The duration.
    /// - Returns: The text, such as "1.20 ms".
    public static func milliseconds(_ duration: Duration) -> String {
        let (seconds, attoseconds) = duration.components
        let value =
            Double(seconds) * millisecondsPerSecond + Double(attoseconds)
            / attosecondsPerMillisecond
        return String(format: "%.2f ms", value)
    }
}
