import Foundation

/// The times of the phone's own data: ISO 8601 in UTC, with milliseconds, so that they sort as
/// text (REQ-USR-4).
internal enum UserTime {
    /// One millisecond, the step that keeps a new time after the newest stored one.
    private static let millisecond = 0.001

    /// The format: `2026-12-18T14:03:22.123Z`.
    private static let style = Date.ISO8601FormatStyle(
        includingFractionalSeconds: true, timeZone: .gmt)

    /// The text of a time.
    ///
    /// - Parameter date: The time.
    /// - Returns: Its ISO 8601 text in UTC.
    internal static func text(of date: Date) -> String {
        date.formatted(style)
    }

    /// The text of a new time, never at or before the newest stored one, so that the newest row
    /// is always first even when the phone's clock went back (REQ-USR-1).
    ///
    /// - Parameters:
    ///   - date: The clock's time.
    ///   - newest: The newest stored time's text, if any.
    /// - Returns: The time's text, or the newest's plus one millisecond.
    internal static func text(of date: Date, after newest: String?) -> String {
        let candidate = text(of: date)
        guard let newest, candidate <= newest, let stored = try? style.parse(newest) else {
            return candidate
        }
        return text(of: stored.addingTimeInterval(millisecond))
    }
}
