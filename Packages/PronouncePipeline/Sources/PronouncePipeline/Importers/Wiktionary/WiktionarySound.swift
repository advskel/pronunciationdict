/// One sound of an entry: a pronunciation when it has an `ipa`.
internal struct WiktionarySound: Decodable, Sendable {
    /// The transcription, between slashes or brackets.
    internal let ipa: String?

    /// Its tags, such as `US` or `obsolete`, then its raw tags, such as `Hong Kong`.
    ///
    /// Raw tags are classified as tags are (R2-29); its `topics` are not read (D-218).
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
        let tagged = try container.decodeIfPresent([String].self, forKey: .tags) ?? []
        let raw = try container.decodeIfPresent([String].self, forKey: .rawTags) ?? []
        tags = tagged + raw
        note = try container.decodeIfPresent(String.self, forKey: .note)
    }
}
