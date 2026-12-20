import Foundation
import PronounceFallback
import PronounceKit

/// The evaluation's report and per-item table (REQ-EVAL-3, REQ-EVAL-4).
internal enum EvaluationReport {
    /// The columns of the per-item table, in order.
    internal static let itemColumns = [
        "category", "half", "spelling", "kind", "context", "answer", "exact", "stress", "close",
        "no_answer",
    ]

    /// Percent in a share.
    private static let percent = 100.0

    /// The search keys of the items left out of every figure: the examples an engine's
    /// instructions give with their answers (D-297).
    private static let exampleKeys = Set(
        AppleModelPrompt.exampleSpellings.map(SpellingKeys.searchKey))

    /// Whether an item is left out of every figure because an engine's instructions give it as
    /// an example (D-297).
    ///
    /// - Parameter item: The item.
    /// - Returns: True for an example's spelling.
    internal static func isLeftOut(_ item: EvaluationItem) -> Bool {
        exampleKeys.contains(SpellingKeys.searchKey(item.record.spelling))
    }

    /// The report of every engine and source evaluated on one date, each with a table of its
    /// shares by category, by half, for names, and for all items; then the head-to-head counts
    /// and the items left out (REQ-EVAL-3, D-296, D-297).
    ///
    /// - Parameters:
    ///   - date: The date of the run, YYYY-MM-DD.
    ///   - engines: Each engine's or source's name and outcomes, in the order to list them.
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
                + "`en-US` one of the matching record (D-291). \"Exact of answered\" is the exact "
                + "share of the items given an answer (D-296). The items an engine's instructions "
                + "give as examples are left out of every figure and listed at the end (D-297).",
        ]
        for (name, outcomes) in engines {
            lines += ["", "## \(name)", ""]
            let counted = outcomes.filter { !isLeftOut($0.item) }
            lines += table(counted)
            let failed = counted.count(where: \.failedCheck)
            lines += [
                "", "Answers rejected by the checks of `08` §1, counted as no answer: \(failed).",
            ]
        }
        lines += headToHead(engines)
        lines += leftOut(engines)
        return lines.joined(separator: "\n") + "\n"
    }

    /// One table: each category, each half, the names, and all items (D-288, D-298).
    ///
    /// - Parameter outcomes: The outcomes of the items counted.
    /// - Returns: The table's lines.
    private static func table(_ outcomes: [EvaluationOutcome]) -> [String] {
        var lines = [
            "| Group | n | Exact | Stress right | Close | No answer | Exact of answered |",
            "|---|---|---|---|---|---|---|",
        ]
        let categories = PipelineConstants.evaluationFloors.map { category, _ in
            (category.title, outcomes.filter { $0.item.category == category })
        }
        let halves = EvaluationHalf.allCases.map { half in
            ("Half: \(half.code)", outcomes.filter { $0.item.half == half })
        }
        let names = outcomes.filter { outcome in
            PipelineConstants.evaluationNameCategories.contains(outcome.item.category)
        }
        for (title, group) in categories + halves + [("Names", names), ("All items", outcomes)] {
            let answered = group.count { $0.score != nil }
            let exact = group.count { $0.score?.isExact == true }
            let cells = [
                share(exact, of: group.count),
                share(group.count { $0.score?.hasRightStress == true }, of: group.count),
                share(group.count { $0.score?.isClose == true }, of: group.count),
                share(group.count - answered, of: group.count),
                share(exact, of: answered),
            ]
            lines.append(
                "| " + ([title, String(group.count)] + cells).joined(separator: " | ") + " |")
        }
        return lines
    }

    /// For each pair of sources whose order is in question and that were both evaluated, how
    /// often only the first, only the second, both, or neither is exact on the items both answer
    /// with different sounds (D-296, D-364).
    ///
    /// - Parameter engines: Every engine's and source's outcomes.
    /// - Returns: The section's lines, or none.
    private static func headToHead(_ engines: [(name: String, outcomes: [EvaluationOutcome])])
        -> [String]
    {
        var lines: [String] = []
        for pair in PipelineConstants.evaluationHeadToHead {
            guard let first = engines.first(where: { $0.name == pair.first })?.outcomes,
                let second = engines.first(where: { $0.name == pair.second })?.outcomes
            else {
                continue
            }
            var counts = (first: 0, second: 0, both: 0, neither: 0, total: 0)
            for (one, other) in zip(first, second) where !isLeftOut(one.item) {
                guard let oneScore = one.score, let otherScore = other.score,
                    let oneIPA = one.answered.flatMap({ try? AmericanIPA($0) }),
                    let otherIPA = other.answered.flatMap({ try? AmericanIPA($0) }),
                    !oneIPA.isSameSound(as: otherIPA)
                else {
                    continue
                }
                counts.total += 1
                // An item may accept several pronunciations, so both can be right (D-364).
                switch (oneScore.isExact, otherScore.isExact) {
                case (true, false):
                    counts.first += 1

                case (false, true):
                    counts.second += 1

                case (true, true):
                    counts.both += 1

                case (false, false):
                    counts.neither += 1
                }
            }
            lines += [
                "", "## \(pair.first) against \(pair.second)", "",
                "Items both answer with different sounds: \(counts.total). Exact: "
                    + "\(pair.first) alone \(counts.first), \(pair.second) alone \(counts.second), "
                    + "both \(counts.both), neither \(counts.neither).",
            ]
        }
        return lines
    }

    /// The items left out of every figure, with each engine's and source's result (D-297).
    ///
    /// - Parameter engines: Every engine's and source's outcomes.
    /// - Returns: The section's lines, or none when no item is left out.
    private static func leftOut(_ engines: [(name: String, outcomes: [EvaluationOutcome])])
        -> [String]
    {
        guard let items = engines.first?.outcomes.map(\.item).filter(isLeftOut), !items.isEmpty
        else {
            return []
        }
        var lines = [
            "", "## Left out (D-297)", "",
            "| Item | " + engines.map(\.name).joined(separator: " | ") + " |",
            "|---|" + String(repeating: "---|", count: engines.count),
        ]
        for item in items {
            let cells = engines.map { engine in
                let outcome = engine.outcomes.first { $0.item == item }
                return outcome?.score.map { $0.isExact ? "exact" : "not exact" } ?? "no answer"
            }
            lines.append("| \(item.record.spelling) | " + cells.joined(separator: " | ") + " |")
        }
        return lines
    }

    /// A count and its share of a total, such as "3 (42.9%)".
    ///
    /// - Parameters:
    ///   - count: The count.
    ///   - total: The total.
    /// - Returns: The cell, or a dash for no total.
    private static func share(_ count: Int, of total: Int) -> String {
        guard total > 0 else {
            return "—"
        }
        return "\(count) (" + String(format: "%.1f", Double(count) / Double(total) * percent)
            + "%)"
    }

    /// The per-item table of one engine, as tab-separated values with a header.
    ///
    /// - Parameter outcomes: The engine's outcomes, in the set's order.
    /// - Returns: The table.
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
