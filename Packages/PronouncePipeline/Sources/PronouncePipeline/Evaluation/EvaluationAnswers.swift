import Foundation

/// The answers file of one engine: one JSON line for each item asked, naming the item by its
/// spelling, kind, and context, with the answer's records in the form of `04` §2 (REQ-EVAL-4).
///
/// `evaluate --engine` writes it, and `evaluate --answers` reads one made elsewhere, such as
/// Apple's model's on an iPhone (D-272) or the generator's (M19). An item with no line, or with
/// an empty answer, has no answer.
internal enum EvaluationAnswers {
    /// The line of one item's answer.
    ///
    /// - Parameters:
    ///   - key: The item.
    ///   - records: The answer's records, each a line of the record format.
    /// - Returns: The line, without its line feed.
    internal static func line(for key: EvaluationKey, records: [String]) -> String {
        let fields = [("spelling", key.spelling), ("kind", key.kind), ("context", key.context)]
            .map { name, value in "\"\(name)\": \(quoted(value))" }
        return "{" + fields.joined(separator: ", ") + ", \"answer\": ["
            + records.joined(separator: ", ") + "]}"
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

    /// Reads an answers file.
    ///
    /// - Parameters:
    ///   - text: The file's text.
    ///   - file: Its path, for errors.
    /// - Returns: Each item's answer, its records as lines of the record format.
    /// - Throws: `PipelineError.invalidRecord` for a line that does not name an item or holds
    ///   no list of records; whether the records are valid is the scorer's question (`08` §1).
    internal static func read(_ text: String, file: String) throws(PipelineError)
        -> [EvaluationKey: [String]]
    {
        var answers: [EvaluationKey: [String]] = [:]
        let lines = text.split(omittingEmptySubsequences: false) { $0 == "\n" || $0 == "\r\n" }
        for (index, line) in lines.enumerated() where !line.allSatisfy(\.isWhitespace) {
            guard
                let object = (try? JSONSerialization.jsonObject(with: Data(line.utf8)))
                    as? [String: Any],
                let spelling = object["spelling"] as? String, let kind = object["kind"] as? String,
                let answer = object["answer"] as? [Any]
            else {
                throw .invalidRecord(
                    file: file,
                    line: index + 1,
                    reason: "an answer line needs spelling, kind, and a list answer"
                )
            }
            let key = EvaluationKey(
                spelling: spelling, kind: kind, context: object["context"] as? String ?? "")
            answers[key] = answer.map { record in
                (try? JSONSerialization.data(
                    withJSONObject: record, options: [.withoutEscapingSlashes, .fragmentsAllowed]))
                    .flatMap { String(data: $0, encoding: .utf8) } ?? ""
            }
        }
        return answers
    }
}
