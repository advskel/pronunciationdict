/// One form of a Wiktionary entry, of which the text and the tags are read.
internal struct WiktionaryForm: Decodable, Sendable {
    /// The form's text.
    internal let form: String

    /// Its tags, such as `romanization`.
    internal let tags: [String]

    /// Decodes a form.
    ///
    /// - Parameter decoder: The decoder.
    /// - Throws: `DecodingError` when a field has the wrong shape.
    internal init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: WiktionaryKey.self)
        form = try container.decodeIfPresent(String.self, forKey: .form) ?? ""
        tags = try container.decodeIfPresent([String].self, forKey: .tags) ?? []
    }
}
