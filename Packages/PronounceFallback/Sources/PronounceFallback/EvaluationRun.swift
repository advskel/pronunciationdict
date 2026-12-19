import Foundation
import PronounceKit

/// Asks an engine the evaluation set's items and writes its answers file, the same way on the
/// Mac (`evaluate --engine`) and on an iPhone (D-294), so what is measured is what ships
/// (REQ-EVAL-4, REQ-FB-10).
public enum EvaluationRun {
    /// The line of one item's answer in the answers file: the item's spelling, kind, and
    /// context, with the answer's records in the form of `04` §2 (REQ-EVAL-4).
    ///
    /// - Parameters:
    ///   - query: The item.
    ///   - records: The answer's records, each a line of the record format.
    /// - Returns: The line, without its line feed.
    public static func line(for query: EvaluationQuery, records: [String]) -> String {
        let fields = [
            ("spelling", query.spelling), ("kind", query.kind), ("context", query.context),
        ]
        .map { name, value in "\"\(name)\": \(quoted(value))" }
        return "{" + fields.joined(separator: ", ") + ", \"answer\": ["
            + records.joined(separator: ", ") + "]}"
    }

    /// Asks the engines one item, as a search asks them: warmed up first, as typing does
    /// (REQ-FB-11), then the spelling, with each engine's time limit, retry, and checks
    /// (P-FB-2, REQ-FB-9, `08` §1).
    ///
    /// - Parameters:
    ///   - query: The item.
    ///   - fallback: The engines.
    /// - Returns: The item's line: the first engine's answer in P-FB-3's order, or none.
    public static func answer(_ query: EvaluationQuery, fallback: Fallback) async -> String {
        await fallback.prewarm()
        let answers = await fallback.answers(for: query.spelling)
        let records = answers.first?.records.map(RecordWriter.line(for:)) ?? []
        return line(for: query, records: records)
    }

    /// A text as a JSON string.
    ///
    /// - Parameter text: The text.
    /// - Returns: The JSON string, with its quotes.
    private static func quoted(_ text: String) -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.withoutEscapingSlashes]
        return (try? encoder.encode(text)).flatMap { String(data: $0, encoding: .utf8) } ?? "\"\""
    }
}
