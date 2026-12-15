import PronounceKit

/// Turns Wiktionary's parts of speech into tags only where a word's pronunciations differ by
/// part of speech (D-142).
internal enum WiktionaryPartsOfSpeech {
    /// The part-of-speech tags of each pronunciation of one spelling and kind.
    ///
    /// When every part of speech the spelling has gives the same pronunciations, none is tagged;
    /// otherwise each pronunciation gets the tags (P-ENT-3) of the parts of speech whose entries
    /// give it. A proper noun gets none.
    ///
    /// - Parameter readings: The entries of one spelling and kind.
    /// - Returns: The tags of each pronunciation, by its IPA text.
    internal static func tags(of readings: [WiktionaryReading]) -> [String: [PronunciationTag]] {
        guard readings.first?.kind == .word else {
            return [:]
        }
        var byPart: [String: Set<String>] = [:]
        for reading in readings where !reading.pronunciations.isEmpty {
            byPart[reading.partOfSpeech, default: []].formUnion(
                reading.pronunciations.map(\.ipa.text))
        }
        let sets = Set(byPart.values)
        guard sets.count > 1 else {
            return [:]
        }
        var tags: [String: [PronunciationTag]] = [:]
        for (part, texts) in byPart {
            guard let tag = WiktionaryTags.partsOfSpeech[part] else {
                continue
            }
            for text in texts where !(tags[text]?.contains(tag) ?? false) {
                tags[text, default: []].append(tag)
            }
        }
        return tags.mapValues { $0.sorted() }
    }
}
