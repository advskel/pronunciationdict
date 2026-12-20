import Foundation

/// The date a row of the drop list or of the override evidence was checked: a real calendar date
/// written YYYY-MM-DD (REQ-MRG-10, D-182, D-188).
internal enum CheckedDate {
    /// Whether a text is a real date written YYYY-MM-DD, exactly: "2026-02-30", "2026-12-16x",
    /// "26-12-16", and "2026-12-1" are not (R4-16).
    ///
    /// - Parameter text: The column's text.
    /// - Returns: True for such a date.
    internal static func isValid(_ text: String) -> Bool {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(identifier: "UTC")
        formatter.dateFormat = "yyyy-MM-dd"
        formatter.isLenient = false
        guard let parsed = formatter.date(from: text) else {
            return false
        }
        // A date that does not come back the same was read leniently (a short year, a day
        // without its zero, or text after it).
        return formatter.string(from: parsed) == text
    }
}
