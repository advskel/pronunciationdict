/// One sense of a Wiktionary entry, of which only the categories are read.
internal struct WiktionarySense: Decodable, Sendable {
    /// The sense's categories, such as "English surnames".
    internal let categories: [String]

    /// Decodes the categories, skipping any that is not text.
    ///
    /// - Parameter decoder: The decoder.
    /// - Throws: `DecodingError` when the field has the wrong shape.
    internal init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: WiktionaryKey.self)
        categories =
            try container.decodeIfPresent([LossyText].self, forKey: .categories)?
            .compactMap(\.text) ?? []
    }
}
