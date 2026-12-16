import PronounceKit

/// Writes a pronunciation's note from its tags (REQ-MRG-6, D-110).
internal enum PronunciationNote {
    /// The text between tags.
    private static let tagSeparator = ", "

    /// The text between the other tags and the usages.
    private static let usageSeparator = ": "

    /// The tags of P-ENT-3 that name a part of speech, noun through numeral (D-147).
    private static let partsOfSpeech: Set<PronunciationTag> = [
        .noun, .verb, .adjective, .adverb, .determiner, .pronoun, .preposition, .interjection,
        .conjunction, .numeral,
    ]

    /// The tags in the order of a note, each once: the tags other than usages in the order of
    /// P-ENT-3, then the usages in code-point order of their texts (REQ-MRG-6).
    ///
    /// Two usages are the same only when their texts have the same scalars, so the result does
    /// not depend on the order the tags arrive in (R1-47).
    ///
    /// - Parameter tags: The tags, in any order, with repeats.
    /// - Returns: The distinct tags, in order.
    internal static func distinct(_ tags: [PronunciationTag]) -> [PronunciationTag] {
        var kept: [PronunciationTag] = []
        // `<` orders usages by their scalars, so two tags are the same exactly when neither
        // comes before the other.
        for tag in tags.sorted() where kept.last.map({ $0 < tag }) ?? true {
            kept.append(tag)
        }
        return kept
    }

    /// Tags without the parts of speech, for the notes of an entry whose American pronunciations
    /// they do not tell apart; usages, `stressed`, and the verb forms stay (REQ-MRG-6, D-147,
    /// D-229).
    ///
    /// - Parameter tags: The tags.
    /// - Returns: Those that are not parts of speech, in order.
    internal static func withoutPartsOfSpeech(_ tags: [PronunciationTag]) -> [PronunciationTag] {
        tags.filter { !partsOfSpeech.contains($0) }
    }

    /// Whether parts of speech tell an entry's American pronunciations apart, so that their notes
    /// name them (REQ-MRG-6, D-147, D-229).
    ///
    /// They do when the entry has more than one American pronunciation and these do not all
    /// carry the same parts of speech: the only pronunciation of *polish* has no note, and
    /// neither have the two of *secreted*, both verbs.
    ///
    /// - Parameter pronunciations: The tags of each American pronunciation of an entry.
    /// - Returns: True when the notes keep their parts of speech.
    internal static func partsOfSpeechTellApart(_ pronunciations: [[PronunciationTag]]) -> Bool {
        Set(pronunciations.map { tags in Set(tags.filter(partsOfSpeech.contains)) }).count > 1
    }

    /// The note of a pronunciation with these tags.
    ///
    /// It lists the tags other than usages in the order of P-ENT-3, then the usage texts in
    /// code-point order, after a colon when other tags come first.
    ///
    /// - Parameter tags: The tags, in any order.
    /// - Returns: The note, or nil when there are no tags.
    internal static func text(of tags: [PronunciationTag]) -> String? {
        var plain: [String] = []
        var usages: [String] = []
        for tag in distinct(tags) {
            if case .usage(let text) = tag {
                usages.append(text)
            } else {
                plain.append(tag.code)
            }
        }
        let parts = [plain, usages].filter { !$0.isEmpty }.map { list in
            list.joined(separator: tagSeparator)
        }
        return parts.isEmpty ? nil : parts.joined(separator: usageSeparator)
    }
}
