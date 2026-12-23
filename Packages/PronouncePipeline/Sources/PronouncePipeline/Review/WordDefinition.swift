/// One of Wiktionary's definitions of a word, one part of a line of
/// `data/work/review/definitions.jsonl` (REQ-REV-13).
internal struct WordDefinition: Codable, Hashable, Sendable {
    /// The part of speech it defines, such as "noun".
    internal let part: String

    /// The definition.
    internal let gloss: String
}
