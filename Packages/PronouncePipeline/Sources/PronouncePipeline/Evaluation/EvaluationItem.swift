import PronounceFallback
import PronounceKit

/// One item of the evaluation set: a record with its accepted pronunciations, its category,
/// why it was chosen, and the sources that verify it (REQ-EVAL-1, D-287, D-288).
internal struct EvaluationItem: Sendable, Hashable {
    /// The spelling, kind, context, and accepted pronunciations.
    internal let record: Record

    /// The category (P-EVAL-2).
    internal let category: EvaluationCategory

    /// Which half of its category the item belongs to (D-288).
    internal let half: EvaluationHalf

    /// Why it was chosen, naming the list it was drawn from (D-288).
    internal let why: String

    /// The sources of its `en-US` pronunciations (D-287).
    internal let sources: [EvaluationSource]

    /// The sources of its original-language pronunciation, if any (D-287).
    internal let originalSources: [EvaluationSource]

    /// The accepted `en-US` pronunciations, each in its own form (REQ-IPA-10).
    internal var accepted: [AmericanIPA] {
        record.pronunciations.compactMap(Self.american)
    }

    /// The item as an engine is asked it (REQ-EVAL-2, D-294).
    internal var query: EvaluationQuery {
        EvaluationQuery(spelling: record.spelling, kind: record.kind.code, context: record.context)
    }

    /// The item's key: its spelling, kind, and context (REQ-ENT-1).
    internal var key: EvaluationKey {
        EvaluationKey(spelling: record.spelling, kind: record.kind.code, context: record.context)
    }

    /// An `en-US` pronunciation read in its own form.
    ///
    /// - Parameter pronunciation: A record's pronunciation.
    /// - Returns: Its American IPA, or nil for an original or an invalid one.
    internal static func american(_ pronunciation: RecordPronunciation) -> AmericanIPA? {
        guard pronunciation.language.isAmericanEnglish else {
            return nil
        }
        let form: IPAForm =
            pronunciation.label?.keepsVowelsBeforeR == true
            ? .keepingVowelsBeforeR : .generalAmerican
        return try? AmericanIPA(pronunciation.ipa, form: form)
    }
}
