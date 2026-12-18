import PronounceKit

/// Turns the engines' answers into the entry a guess shows (REQ-FB-6, REQ-FB-7, D-268).
public enum GuessEntries {
    /// The entry of a query's answers: one card for all of them (D-268).
    ///
    /// Its kind and context are the first that is not `word`, which only Apple's on-phone model
    /// gives, else `word`. Its pronunciations are each engine's in P-FB-3's order, labeled
    /// `guess` when American (REQ-FB-7) and `original` otherwise, with the engine as their
    /// source, its confidence (P-CONF-8), and never reviewed (REQ-ANS-6). Two that are the same
    /// (REQ-MRG-2) are one, shown as the first engine wrote it, with both engines as sources and
    /// P-CONF-7's confidence (REQ-FB-6).
    ///
    /// - Parameter answers: The answers, in P-FB-3's order.
    /// - Returns: The entry, alone; none when no record makes one.
    public static func entries(from answers: [EngineAnswer]) -> [Entry] {
        var pronunciations: [Pronunciation] = []
        var heading: Record?
        for answer in answers {
            for record in answer.records {
                let added = record.pronunciations.compactMap { pronunciation(of: $0, in: answer) }
                guard added.contains(where: \.language.isAmericanEnglish) else {
                    continue
                }
                if heading == nil || (heading?.kind == .word && record.kind != .word) {
                    heading = record
                }
                for pronunciation in added {
                    pronunciations = joining(pronunciation, to: pronunciations)
                }
            }
        }
        guard let heading,
            let entry = try? Entry(
                spelling: heading.spelling,
                kind: heading.kind,
                pronunciations: pronunciations,
                context: heading.context,
                detail: heading.detail
            )
        else {
            return []
        }
        return [entry]
    }

    /// One record pronunciation as a guess's pronunciation.
    ///
    /// - Parameters:
    ///   - pronunciation: The record's pronunciation.
    ///   - answer: The answer it is from.
    /// - Returns: The pronunciation, or nil when it is not valid.
    private static func pronunciation(
        of pronunciation: RecordPronunciation, in answer: EngineAnswer
    ) -> Pronunciation? {
        try? Pronunciation(
            ipa: pronunciation.ipa,
            language: pronunciation.language,
            label: pronunciation.language.isAmericanEnglish ? .guess : .original,
            sources: [answer.source],
            confidence: answer.confidence,
            reviewed: false
        )
    }

    /// A pronunciation added to those before it: joined to an earlier one that is the same
    /// (REQ-MRG-2, REQ-FB-6), else placed after them (P-FB-3).
    ///
    /// - Parameters:
    ///   - pronunciation: The pronunciation.
    ///   - earlier: The pronunciations before it.
    /// - Returns: The pronunciations with it.
    private static func joining(_ pronunciation: Pronunciation, to earlier: [Pronunciation])
        -> [Pronunciation]
    {
        let same = earlier.firstIndex { other in
            guard other.language == pronunciation.language,
                !other.sources.contains(where: pronunciation.sources.contains)
            else {
                return false
            }
            guard let first = other.americanIPA, let second = pronunciation.americanIPA else {
                return other.ipa == pronunciation.ipa
            }
            return first.isSameSound(as: second)
        }
        guard let same else {
            return earlier + [pronunciation]
        }
        let other = earlier[same]
        guard
            let joined = try? Pronunciation(
                ipa: other.ipa,
                language: other.language,
                label: other.label,
                sources: other.sources + pronunciation.sources,
                confidence: FallbackConstants.agreedConfidence,
                reviewed: false
            )
        else {
            return earlier + [pronunciation]
        }
        var all = earlier
        all[same] = joined
        return all
    }
}
