/// One sound of an entry: a pronunciation when it has an `ipa`.
internal struct WiktionarySound: Decodable, Sendable {
    /// The transcription, between slashes or brackets.
    internal let ipa: String?

    /// Its tags, such as `US` or `obsolete`.
    internal let tags: [String]

    /// A note in free text, such as "Dublin".
    internal let note: String?

    /// Decodes a sound.
    ///
    /// - Parameter decoder: The decoder.
    /// - Throws: `DecodingError` when a field has the wrong shape.
    internal init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: WiktionaryKey.self)
        ipa = try container.decodeIfPresent(String.self, forKey: .ipa)
        tags = try container.decodeIfPresent([String].self, forKey: .tags) ?? []
        note = try container.decodeIfPresent(String.self, forKey: .note)
    }
}
