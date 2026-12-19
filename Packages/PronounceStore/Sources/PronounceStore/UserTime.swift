import Foundation

/// The times of the phone's own data: ISO 8601 in UTC, with milliseconds, so that they sort as
/// text (REQ-USR-4).
///
/// The arithmetic is in whole milliseconds, never in a binary fraction of a second, so that a
/// time one millisecond after another is always written as a later text (R3-1).
internal enum UserTime {
    /// Milliseconds in a second.
    private static let millisecondsPerSecond: Int64 = 1_000

    /// The digits of the fraction: milliseconds.
    private static let fractionDigits = 3

    /// The format of a whole second, `2026-12-18T14:03:22Z`; the milliseconds are put in before
    /// the `Z`.
    private static let wholeSecondStyle = Date.ISO8601FormatStyle(timeZone: .gmt)

    /// The text of a time.
    ///
    /// - Parameter date: The time.
    /// - Returns: Its ISO 8601 text in UTC, to the nearest millisecond.
    internal static func text(of date: Date) -> String {
        text(ofMilliseconds: milliseconds(of: date))
    }

    /// The text of a new time, never at or before the newest stored one, so that the newest row
    /// is always first even when the phone's clock went back (REQ-USR-1).
    ///
    /// - Parameters:
    ///   - date: The clock's time.
    ///   - newest: The newest stored time's text, if any.
    /// - Returns: The time's text, or the newest's plus one millisecond.
    internal static func text(of date: Date, after newest: String?) -> String {
        let candidate = milliseconds(of: date)
        guard let newest, let stored = milliseconds(in: newest), candidate <= stored else {
            return text(ofMilliseconds: candidate)
        }
        // R3-1: one whole millisecond, so the text is strictly after the newest.
        return text(ofMilliseconds: stored + 1)
    }

    /// A time in whole milliseconds since 1970.
    ///
    /// - Parameter date: The time.
    /// - Returns: Its milliseconds, rounded to the nearest.
    private static func milliseconds(of date: Date) -> Int64 {
        Int64((date.timeIntervalSince1970 * Double(millisecondsPerSecond)).rounded())
    }

    /// The text of a time in whole milliseconds since 1970.
    ///
    /// - Parameter milliseconds: The time.
    /// - Returns: Its ISO 8601 text in UTC, such as `2026-12-18T14:03:22.123Z`.
    private static func text(ofMilliseconds milliseconds: Int64) -> String {
        let seconds = floorDivision(milliseconds, millisecondsPerSecond)
        let fraction = milliseconds - seconds * millisecondsPerSecond
        let whole = Date(timeIntervalSince1970: TimeInterval(seconds)).formatted(wholeSecondStyle)
        let digits = String(fraction)
        let padded = String(repeating: "0", count: fractionDigits - digits.count) + digits
        return "\(whole.dropLast()).\(padded)Z"
    }

    /// The whole milliseconds of a stored time's text.
    ///
    /// - Parameter text: The text, such as `2026-12-18T14:03:22.123Z`.
    /// - Returns: Its milliseconds since 1970, or nil when it is not in the format.
    private static func milliseconds(in text: String) -> Int64? {
        guard text.hasSuffix("Z"), let dot = text.lastIndex(of: ".") else {
            return nil
        }
        let fraction = text[text.index(after: dot)..<text.index(before: text.endIndex)]
        guard fraction.count == fractionDigits, fraction.allSatisfy(\.isASCII),
            let value = Int64(fraction),
            let whole = try? wholeSecondStyle.parse(String(text[..<dot]) + "Z")
        else {
            return nil
        }
        return Int64(whole.timeIntervalSince1970) * millisecondsPerSecond + value
    }

    /// Division rounded down, so that a time before 1970 still has a fraction from 0 to 999.
    ///
    /// - Parameters:
    ///   - dividend: The number divided.
    ///   - divisor: The positive number it is divided by.
    /// - Returns: The quotient, rounded toward minus infinity.
    private static func floorDivision(_ dividend: Int64, _ divisor: Int64) -> Int64 {
        let quotient = dividend / divisor
        return dividend % divisor < 0 ? quotient - 1 : quotient
    }
}
