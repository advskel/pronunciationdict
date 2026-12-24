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

    /// The texts of P-UI-3 that sources use for when a sound is used, in plain words; an empty one
    /// is left out.
    private static let plainWords: [String: String] = [
        "strong form": "when stressed", "stressed form": "when stressed",
        "stressed": "when stressed", "weak form": "when unstressed",
        "unstressed form": "when unstressed", "unstressed": "when unstressed",
        "prevocalic": "before vowels", "weak form before vowels": "before vowels",
        "weak form before consonants": "before consonants", "rhotic": "",
    ]

    /// What separates two texts that one source gives as one usage.
    private static let usagePartSeparator = "; "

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

    /// Tags without those of a sense, the parts of speech and the verb forms, for the notes of
    /// what is no `word` and of a word that the review covers (REQ-MRG-6, REQ-REV-4).
    ///
    /// - Parameter tags: The tags.
    /// - Returns: The others, in order.
    internal static func withoutSense(_ tags: [PronunciationTag]) -> [PronunciationTag] {
        tags.filter { !$0.isInSense }
    }

    /// The tags that say only when a sound is used, those of P-UI-3 (REQ-REV-4).
    ///
    /// - Parameter tags: The tags.
    /// - Returns: Those, in order.
    internal static func circumstances(_ tags: [PronunciationTag]) -> [PronunciationTag] {
        tags.filter { tag in
            switch tag {
            case .usage(let text):
                text.components(separatedBy: usagePartSeparator)
                    .contains { plainWords[$0]?.isEmpty == false }

            default:
                tag == .stressed
            }
        }
    }

    /// A usage in plain words: each part of it that P-UI-3 lists in the words it gives, or the
    /// usage as it is when none is.
    ///
    /// - Parameter usage: The usage's text.
    /// - Returns: The texts; none for one that is left out.
    private static func plainTexts(of usage: String) -> [String] {
        let parts = usage.components(separatedBy: usagePartSeparator)
        guard parts.contains(where: { plainWords[$0] != nil }) else {
            return [usage]
        }
        return parts.map { plainWords[$0] ?? $0 }.filter { !$0.isEmpty }
    }

    /// The notes of an entry's American pronunciations once the review has changed them, without
    /// the parts of speech where these tell them apart no more (REQ-MRG-6): the one sound that is
    /// left of *overburden* does not say "noun, verb".
    ///
    /// - Parameter notes: The notes, as `text(of:)` writes them.
    /// - Returns: The notes, in the same order.
    internal static func settled(_ notes: [String?]) -> [String?] {
        let read = notes.map { $0.map(tags(of:)) ?? [] }
        guard !partsOfSpeechTellApart(read) else {
            return notes
        }
        return read.map { text(of: withoutPartsOfSpeech($0)) }
    }

    /// The tags that a note was written from, its usages as one.
    ///
    /// - Parameter note: The note.
    /// - Returns: The tags.
    private static func tags(of note: String) -> [PronunciationTag] {
        let parts = note.components(separatedBy: usageSeparator)
        let codes = parts[0].components(separatedBy: tagSeparator)
        let named = codes.compactMap(PronunciationTag.init(code:))
        guard named.count == codes.count else {
            return [.usage(note)]
        }
        let usage = parts.dropFirst().joined(separator: usageSeparator)
        return usage.isEmpty ? named : named + [.usage(usage)]
    }

    /// The note of a pronunciation with these tags.
    ///
    /// It lists the tags other than usages and `stressed` in the order of P-ENT-3, then the usage
    /// texts in plain words (P-UI-3), each once, in code-point order of the sources' texts, after a
    /// colon when other tags come first.
    ///
    /// - Parameter tags: The tags, in any order.
    /// - Returns: The note, or nil when there are no tags.
    internal static func text(of tags: [PronunciationTag]) -> String? {
        var plain: [String] = []
        var usages: [String] = []
        // R1-47: two texts are the same only when their scalars are.
        var said: Set<ExactText> = []
        for tag in distinct(tags) {
            switch tag {
            case .usage(let text):
                usages += plainTexts(of: text).filter { said.insert(ExactText($0)).inserted }

            case .stressed:
                usages += plainTexts(of: tag.code)
                    .filter { said.insert(ExactText($0)).inserted }

            default:
                plain.append(tag.code)
            }
        }
        let parts = [plain, usages].filter { !$0.isEmpty }.map { list in
            list.joined(separator: tagSeparator)
        }
        return parts.isEmpty ? nil : parts.joined(separator: usageSeparator)
    }
}
