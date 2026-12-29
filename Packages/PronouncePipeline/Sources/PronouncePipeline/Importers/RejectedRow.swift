import PronounceKit

/// One row an importer rejected or skipped, for the log of `05` §1 (REQ-IMP-2).
internal struct RejectedRow: Equatable {
    /// The log's first line: the names of its columns.
    internal static let logHeader = "location\treason\tsymbol\trow"

    /// Where the row is, such as `line 12` or a Misaki key and tag.
    internal let location: String

    /// Why it was rejected.
    internal let reason: RejectReason

    /// The row as the source writes it.
    internal let text: String

    /// The row as one line of the log: its place, reason, symbol, and text, separated by tabs.
    internal var logLine: String {
        [location, reason.description, reason.symbol ?? "", text]
            .map { $0.replacing("\t", with: " ").replacing("\n", with: " ") }
            .joined(separator: "\t")
    }

    /// The row of an AI answer for a title or several names (D-521).
    ///
    /// - Parameter record: The answer.
    /// - Returns: The row.
    internal static func noName(_ record: Record) -> Self {
        Self(location: record.spelling, reason: .noName, text: record.spelling)
    }
}
