import Foundation
import PronounceFallback
import PronounceKit

/// The text of a saved answer's `records` and `engines` columns (REQ-USR-3).
internal enum SavedAnswerText {
    /// What joins the engines in the `engines` column.
    private static let engineJoin = ","

    /// The columns' text for some answers.
    ///
    /// - Parameter answers: The answers, in P-FB-3's order.
    /// - Returns: The `records` column, a JSON array of each engine's record lines, and the
    ///   `engines` column, the engines that answered joined by commas.
    internal static func text(of answers: [EngineAnswer]) -> (records: String, engines: String) {
        let saved = answers.map { answer in
            SavedEngineRecords(
                engine: answer.source.rawValue, records: answer.records.map(RecordWriter.line))
        }
        let data = (try? JSONEncoder().encode(saved)) ?? Data()
        let engines = answers.map(\.source.rawValue).joined(separator: engineJoin)
        return (String(bytes: data, encoding: .utf8) ?? "", engines)
    }

    /// The answers a `records` column holds, each engine's records read and checked again.
    ///
    /// - Parameters:
    ///   - records: The column's text.
    ///   - query: The query the answer is for.
    ///   - fallback: The engines, for each one's confidence (P-CONF-8).
    /// - Returns: The answers; none when any part cannot be read.
    internal static func answers(from records: String, query: String, fallback: Fallback)
        -> [EngineAnswer]
    {
        let data = Data(records.utf8)
        guard let saved = try? JSONDecoder().decode([SavedEngineRecords].self, from: data) else {
            return []
        }
        var answers: [EngineAnswer] = []
        for engine in saved {
            guard let checked = try? AnswerCheck.check(lines: engine.records, query: query) else {
                return []
            }
            let source = SourceCode(rawValue: engine.engine)
            let confidence = fallback.confidence(of: source)
            answers.append(EngineAnswer(source: source, confidence: confidence, records: checked))
        }
        return answers
    }
}
