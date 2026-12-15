/// A number that the Wiktionary extract may write as a number or as text.
internal struct WiktionaryNumber: Decodable, Sendable {
    /// The number, nil when the text is not one.
    internal let value: Int?

    /// Decodes a number or a numeral.
    ///
    /// - Parameter decoder: The decoder.
    /// - Throws: `DecodingError` when the value is neither.
    internal init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let number = try? container.decode(Int.self) {
            value = number
        } else {
            value = Int(try container.decode(String.self))
        }
    }
}
