import PronounceKit

/// Turns the engines' answers into the entries a guess shows (REQ-FB-6, REQ-FB-7).
public enum GuessEntries {
    /// The entries: each record of each answer, in P-FB-3's order.
    ///
    /// Its `en-US` pronunciations are labeled `guess` (REQ-FB-7) and its others `original`, with
    /// the engine as their source, the engine's confidence (P-CONF-8), and never reviewed
    /// (REQ-ANS-6). Joining the same answer from two engines waits for Apple's model (REQ-FB-6,
    /// M17).
    ///
    /// - Parameter answers: The answers, in P-FB-3's order.
    /// - Returns: The entries; a record that cannot make one is left out.
    public static func entries(from answers: [EngineAnswer]) -> [Entry] {
        answers.flatMap { answer in
            answer.records.compactMap { record in
                entry(from: record, answer: answer)
            }
        }
    }

    /// One record's entry.
    ///
    /// - Parameters:
    ///   - record: The record.
    ///   - answer: The answer it is from.
    /// - Returns: The entry, or nil when it is not valid.
    private static func entry(from record: Record, answer: EngineAnswer) -> Entry? {
        let pronunciations = record.pronunciations.compactMap { pronunciation in
            try? Pronunciation(
                ipa: pronunciation.ipa,
                language: pronunciation.language,
                label: pronunciation.language.isAmericanEnglish ? .guess : .original,
                sources: [answer.source],
                confidence: answer.confidence,
                reviewed: false
            )
        }
        guard pronunciations.contains(where: \.language.isAmericanEnglish) else {
            return nil
        }
        return try? Entry(
            spelling: record.spelling,
            kind: record.kind,
            pronunciations: pronunciations,
            context: record.context,
            detail: record.detail
        )
    }
}
