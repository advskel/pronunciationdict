import PronounceKit

/// A word split by its senses with what Wiktionary defines for its parts of speech, one line of
/// `data/work/review/definitions.jsonl`, for the explainers of REQ-REV-13.
internal struct DefinedWord: Codable, Hashable, Sendable {
    /// One definition.
    internal struct Definition: Codable, Hashable, Sendable {
        /// The part of speech, by its tag's code (P-ENT-3).
        internal let part: String

        /// The definition.
        internal let gloss: String
    }

    /// The word.
    internal let spelling: String

    /// The first definitions of each part of speech.
    internal let definitions: [Definition]

    /// Takes the first definitions of each part of speech of a word.
    ///
    /// - Parameters:
    ///   - spelling: The word.
    ///   - wiktionary: Wiktionary's definitions.
    internal init(_ spelling: String, from wiktionary: WiktionaryDefinitions) {
        self.spelling = spelling
        var counts: [String: Int] = [:]
        definitions = wiktionary.definitions(of: spelling).compactMap { definition in
            guard let part = WiktionaryTags.partsOfSpeech[definition.part]?.code,
                counts[part, default: 0] < PipelineConstants.definitionsOfPart
            else {
                return nil
            }
            counts[part, default: 0] += 1
            return Definition(part: part, gloss: definition.gloss)
        }
    }
}
