import Foundation

/// The evaluation's report and per-item table (REQ-EVAL-3, REQ-EVAL-4).
internal enum EvaluationReport {
    /// The columns of the per-item table, in order.
    internal static let itemColumns = [
        "category", "half", "spelling", "kind", "context", "answer", "exact", "stress", "close",
        "no_answer",
    ]

    /// Percent in a share.
    private static let percent = 100.0

    /// The report of every engine evaluated on one date, each with a table of its shares by
    /// category and for all items.
    ///
    /// - Parameters:
    ///   - date: The date of the run, YYYY-MM-DD.
    ///   - engines: Each engine's name and outcomes, in the order to list them.
    /// - Returns: The report in Markdown.
    internal static func markdown(
        date: String, engines: [(name: String, outcomes: [EvaluationOutcome])]
    )
        -> String
    {
        var lines = [
            "# Evaluation, \(date)", "",
            "Each answer is scored against the evaluation set's accepted pronunciations "
                + "(`08` §3, REQ-EVAL-3): exact by REQ-MRG-2's comparison, the primary stress on "
                + "the right syllable, and close, at most one phoneme off with the stress right "
                + "(P-EVAL-3, D-290). The shares nest. The pronunciation scored is the first "
                + "`en-US` one of the matching record (D-291).",
        ]
        for (name, outcomes) in engines {
            lines += ["", "## \(name)", ""]
            lines += table(outcomes)
            let failed = outcomes.count(where: \.failedCheck)
            lines += [
                "", "Answers rejected by the checks of `08` §1, counted as no answer: \(failed).",
            ]
        }
        return lines.joined(separator: "\n") + "\n"
    }

    /// One engine's table.
    ///
    /// - Parameter outcomes: Its outcomes.
    /// - Returns: The table's lines.
    private static func table(_ outcomes: [EvaluationOutcome]) -> [String] {
        var lines = [
            "| Category | n | Exact | Stress right | Close | No answer |",
            "|---|---|---|---|---|---|",
        ]
        let rows =
            PipelineConstants.evaluationFloors.map { category, _ in
                (category.title, outcomes.filter { $0.item.category == category })
            } + [("All items", outcomes)]
        for (title, group) in rows {
            let cells = [
                group.count { $0.score?.isExact == true },
                group.count { $0.score?.hasRightStress == true },
                group.count { $0.score?.isClose == true },
                group.count { $0.score == nil },
            ].map { share($0, of: group.count) }
            lines.append(
                "| " + ([title, String(group.count)] + cells).joined(separator: " | ") + " |")
        }
        return lines
    }

    /// A count with its share, such as "12 (40.0%)".
    ///
    /// - Parameters:
    ///   - count: The count.
    ///   - total: The whole.
    /// - Returns: The text; a dash for an empty group.
    private static func share(_ count: Int, of total: Int) -> String {
        guard total > 0 else {
            return "—"
        }
        return "\(count) (" + String(format: "%.1f", Double(count) / Double(total) * percent)
            + "%)"
    }

    /// The per-item table of one engine, with a header.
    ///
    /// - Parameter outcomes: Its outcomes.
    /// - Returns: The table's text.
    internal static func items(_ outcomes: [EvaluationOutcome]) -> String {
        let rows = outcomes.map { outcome in
            let item = outcome.item
            let flag = { (value: Bool) in value ? "1" : "0" }
            return [
                item.category.rawValue, item.half.code, item.record.spelling,
                item.record.kind.code, item.record.context, outcome.answered ?? "",
                flag(outcome.score?.isExact ?? false), flag(outcome.score?.hasRightStress ?? false),
                flag(outcome.score?.isClose ?? false), flag(outcome.score == nil),
            ].joined(separator: "\t")
        }
        return ([itemColumns.joined(separator: "\t")] + rows).joined(separator: "\n") + "\n"
    }
}
