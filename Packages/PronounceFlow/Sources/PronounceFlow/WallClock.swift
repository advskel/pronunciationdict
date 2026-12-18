import Foundation

/// The time of day the phone's own data records, injected so that tests choose it
/// (REQ-USR-4, REQ-DEV-5).
public struct WallClock: Sendable {
    /// The phone's clock.
    public static let system = Self { Date() }

    /// Reads the time.
    private let reader: @Sendable () -> Date

    /// Makes a clock.
    ///
    /// - Parameter now: Gives the time now.
    @preconcurrency
    public init(now: @escaping @Sendable () -> Date) {
        reader = now
    }

    /// The time now.
    ///
    /// - Returns: The time.
    public func now() -> Date {
        reader()
    }
}
