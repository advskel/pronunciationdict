import PronounceKit

/// How one engine's answer for one item scored (REQ-EVAL-3, D-290, D-291).
internal struct EvaluationOutcome: Sendable, Hashable {
    /// The item.
    internal let item: EvaluationItem

    /// The pronunciation scored, or nil for no answer.
    internal let answered: String?

    /// The score, or nil for no answer.
    internal let score: PronunciationScore?

    /// Whether an answer was given but failed the checks of `08` §1.
    internal let failedCheck: Bool

    /// Scores an item's answer.
    ///
    /// The pronunciation scored is the first `en-US` one of the record that matches the item by
    /// kind and context, else by kind, else the first record, passing over records without an
    /// `en-US` pronunciation (D-291). An answer `08` §1 rejects is no answer.
    ///
    /// - Parameters:
    ///   - item: The item.
    ///   - answer: The answer's records as lines of the record format, empty when the item was
    ///     not answered.
    internal init(item: EvaluationItem, answer: [String]) {
        self.item = item
        let scored = Self.scored(item: item, answer: answer)
        answered = scored.answered?.text
        score = scored.answered.map { PronunciationScore(answer: $0, accepted: item.accepted) }
        failedCheck = scored.failedCheck
    }

    /// Finds the pronunciation to score (D-291).
    ///
    /// - Parameters:
    ///   - item: The item.
    ///   - answer: The answer's lines, empty for no answer.
    /// - Returns: The pronunciation, or nil for no answer, and whether `08` §1 rejected it.
    private static func scored(item: EvaluationItem, answer: [String])
        -> (answered: AmericanIPA?, failedCheck: Bool)
    {
        guard !answer.isEmpty else {
            return (nil, false)
        }
        guard let records = try? AnswerCheck.check(lines: answer, query: item.record.spelling)
        else {
            return (nil, true)
        }
        return (picked(from: records, for: item)?.ipa, false)
    }

    /// The record whose pronunciation is scored, and that pronunciation: of the records with an
    /// American pronunciation, the one matching the item's kind and context, else its kind,
    /// else the first (D-291, D-296).
    ///
    /// - Parameters:
    ///   - records: An answer's or a source's records for the item's spelling.
    ///   - item: The item.
    /// - Returns: The record and its first American pronunciation, or nil when none has one.
    internal static func picked(from records: [Record], for item: EvaluationItem)
        -> (record: Record, ipa: AmericanIPA)?
    {
        let american = records.compactMap { record in
            record.pronunciations.lazy.compactMap(EvaluationItem.american).first.map { ipa in
                (record: record, ipa: ipa)
            }
        }
        let kind = item.record.kind
        return american.first { candidate in
            candidate.record.kind == kind && candidate.record.context == item.record.context
        } ?? american.first { $0.record.kind == kind } ?? american.first
    }
}
