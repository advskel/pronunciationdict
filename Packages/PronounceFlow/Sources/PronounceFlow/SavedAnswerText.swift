import Foundation
import PronounceFallback
import PronounceKit

/// The text of a saved answer's `records` and `engines` columns (REQ-USR-3, D-284).
internal enum SavedAnswerText {
    /// What joins the engines in the `engines` column.
    private static let engineJoin = ","

    /// The columns' text for some answers and the engines that were asked for them.
    ///
    /// - Parameters:
    ///   - answers: The answers, in P-FB-3's order.
    ///   - asked: Every engine that was asked, in P-FB-3's order, whether it answered or not
    ///     (D-284).
    /// - Returns: The `records` column, a JSON array of each asked engine's record lines, none
    ///   for an engine that gave nothing, and the `engines` column, the engines that were asked
    ///   joined by commas.
    internal static func text(of answers: [EngineAnswer], asked: [SourceCode])
        -> (records: String, engines: String)
    {
        // An engine that answered was asked, whatever the list says.
        let engines = asked + answers.map(\.source).filter { !asked.contains($0) }
        let saved = engines.map { engine in
            let records = answers.first { $0.source == engine }?.records ?? []
            return SavedEngineRecords(
                engine: engine.rawValue, records: records.map(RecordWriter.line))
        }
        let data = (try? JSONEncoder().encode(saved)) ?? Data()
        let column = engines.map(\.rawValue).joined(separator: engineJoin)
        return (String(bytes: data, encoding: .utf8) ?? "", column)
    }

    /// The saved answer two columns hold, each engine's records read and checked again.
    ///
    /// An engine in either column was asked: the `engines` column of an answer saved before
    /// D-284 names only those that answered. An answer from an engine this build does not have
    /// is kept (REQ-SAVE-2, D-284).
    ///
    /// - Parameters:
    ///   - records: The `records` column's text.
    ///   - engines: The `engines` column's text.
    ///   - query: The query the answer is for.
    ///   - fallback: The engines, for each one's confidence (P-CONF-8).
    /// - Returns: The saved answer; nil when any part cannot be read or no engine answered.
    internal static func answer(
        from records: String, engines: String, query: String, fallback: Fallback
    ) -> SavedAnswer? {
        let data = Data(records.utf8)
        guard let saved = try? JSONDecoder().decode([SavedEngineRecords].self, from: data) else {
            return nil
        }
        var answers: [EngineAnswer] = []
        var asked = Set(
            engines.split(separator: Character(engineJoin)).map { SourceCode(rawValue: String($0)) }
        )
        for engine in saved {
            let source = SourceCode(rawValue: engine.engine)
            asked.insert(source)
            // D-284: an engine that was asked and gave nothing has no records.
            guard !engine.records.isEmpty else {
                continue
            }
            guard let checked = try? AnswerCheck.check(lines: engine.records, query: query) else {
                return nil
            }
            let confidence = fallback.confidence(of: source)
            answers.append(EngineAnswer(source: source, confidence: confidence, records: checked))
        }
        guard !answers.isEmpty else {
            return nil
        }
        return SavedAnswer(answers: fallback.ordered(answers), asked: asked)
    }
}
