import Foundation

/// The answers file of one engine: one JSON line for each item asked, naming the item by its
/// spelling, kind, and context, with the answer's records in the form of `04` §2 (REQ-EVAL-4).
///
/// `EvaluationRun` writes it for `evaluate --engine` and on an iPhone (D-294), and
/// `evaluate --answers` reads one made elsewhere, such as Apple's model's on an iPhone (D-272).
/// The generator's record lines are read by `evaluate --records` instead (REQ-EVAL-4, R4-9). An
/// item with no line, or with an empty answer, has no answer.
internal enum EvaluationAnswers {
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
