import Foundation

/// One item of the evaluation set as an engine is asked it: its spelling, with the kind and
/// context that name the item in the answers file (REQ-EVAL-2, REQ-EVAL-4).
///
/// An on-phone engine is asked the spelling only, as a search asks it (D-294); the kind and the
/// context only tell the items apart.
public struct EvaluationQuery: Sendable, Hashable {
    /// The spelling, which is what is asked.
    public let spelling: String

    /// The item's kind, as its code (P-ENT-1).
    public let kind: String

    /// The item's context; empty for a `word` or a `name`.
    public let context: String

    /// Makes a query.
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - kind: The kind's code.
    ///   - context: The context; empty for none.
    public init(spelling: String, kind: String, context: String = "") {
        self.spelling = spelling
        self.kind = kind
        self.context = context
    }

    /// Reads the queries of the evaluation set's lines (`data/eval/testset.jsonl`).
    ///
    /// Only each line's spelling, kind, and context are read; whether the items are valid is
    /// the pipeline's check (REQ-EVAL-1).
    ///
    /// - Parameter text: The set's text, one JSON object a line.
    /// - Returns: The queries, in the set's order; a line without a spelling and a kind is
    ///   passed over.
    public static func read(_ text: String) -> [Self] {
        text.split(whereSeparator: \.isNewline).compactMap { line in
            guard
                let object = (try? JSONSerialization.jsonObject(with: Data(line.utf8)))
                    as? [String: Any],
                let read = object["spelling"] as? String,
                let readKind = object["kind"] as? String
            else {
                return nil
            }
            return Self(
                spelling: read, kind: readKind, context: object["context"] as? String ?? "")
        }
    }
}
