import Foundation
import PronounceKit
import PronounceStore

/// Measures our pronunciations against a reference's rows (REQ-EVAL-7, D-434, D-445).
internal struct ReferenceComparison: Sendable {
    /// The last build.
    internal let dictionary: DictionaryReader

    /// Each search key's popularity (P-SRCH-7).
    internal let popularity: [String: Int]

    /// Measures every row, several at a time.
    ///
    /// - Parameter rows: The rows.
    /// - Returns: What became of each, in the rows' order.
    /// - Throws: `PipelineError.unreadableFile` when the dictionary cannot be read.
    internal func outcomes(of rows: [ReferenceRow]) async throws(PipelineError) -> [RowOutcome] {
        try await ParallelWork.map(rows, together: PipelineConstants.comparedTogether) { rows in
            var outcomes: [RowOutcome] = []
            for row in rows {
                let entries = try await dictionary.entries(forKey: row.key)
                outcomes.append(outcome(of: row, entries: entries))
            }
            return outcomes
        }
    }

    /// Measures one row.
    ///
    /// A row about one person or place is compared with that entry; one whose sounds are all for
    /// people, or all for places, with our entries of those kinds when there are any.
    ///
    /// - Parameters:
    ///   - row: The row.
    ///   - entries: The entries of its key.
    /// - Returns: What became of it.
    internal func outcome(of row: ReferenceRow, entries: [Entry]) -> RowOutcome {
        let all = ShownSound.all(of: entries, for: row.spelling)
        guard !all.isEmpty else {
            return .missing
        }
        var shown = all
        if let about = row.about {
            let whole = SpellingKeys.searchKey(about + " " + row.spelling)
            shown = all.filter { SpellingKeys.searchKey($0.entry.context) == whole }
        } else {
            let ofKind = all.filter { row.kinds.contains($0.entry.kind) }
            shown = ofKind.isEmpty ? all : ofKind
        }
        guard !shown.isEmpty else {
            return .noSuchPerson
        }
        let isWhole = row.about == nil && shown.count == all.count
        return ComparedRow.measuring(
            row, against: shown, isWhole: isWhole, popularity: popularity[row.key] ?? 0
        )
        .map(RowOutcome.compared) ?? .unread
    }
}
