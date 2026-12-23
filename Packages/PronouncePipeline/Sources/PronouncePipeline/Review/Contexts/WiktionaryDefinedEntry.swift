/// A line of the kaikki.org extract, of which only the definitions are read (REQ-REV-8).
internal struct WiktionaryDefinedEntry: Decodable, Sendable {
    /// The keys read.
    private enum CodingKeys: String, CodingKey {
        /// The part of speech.
        case part = "pos"

        /// The senses.
        case senses = "senses"
    }

    /// The part of speech, as Wiktionary names it.
    internal let part: String

    /// The senses.
    internal let senses: [WiktionaryDefinedSense]

    /// Decodes a line.
    ///
    /// - Parameter decoder: The decoder.
    /// - Throws: `DecodingError` when a field has the wrong shape.
    internal init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        part = try container.decodeIfPresent(String.self, forKey: .part) ?? ""
        senses = try container.decodeIfPresent([WiktionaryDefinedSense].self, forKey: .senses) ?? []
    }
}
