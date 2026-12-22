import PronounceKit

/// Which of a pronunciation's tags its note says (REQ-MRG-6, REQ-REV-4).
internal enum NotedTags: Sendable {
    /// Every tag, of a `word` whose parts of speech tell its pronunciations apart.
    case all

    /// Only those of P-UI-3, of an entry split by the review.
    case circumstances

    /// All but the parts of speech, of a `word` that they do not tell apart.
    case withoutPartsOfSpeech

    /// All but the parts of speech and the verb forms, of what is no `word` and of a word that the
    /// review left whole.
    case withoutSense

    /// The tags the note says.
    ///
    /// - Parameter tags: The pronunciation's tags.
    /// - Returns: Those, in order.
    internal func kept(_ tags: [PronunciationTag]) -> [PronunciationTag] {
        switch self {
        case .all:
            tags

        case .circumstances:
            PronunciationNote.circumstances(tags)

        case .withoutPartsOfSpeech:
            PronunciationNote.withoutPartsOfSpeech(tags)

        case .withoutSense:
            PronunciationNote.withoutSense(tags)
        }
    }
}
