/// A sound chosen as an American pronunciation (A-7, D-140): the transcription to read, its tags,
/// and the usage its note gives.
internal struct WiktionaryChosenSound: Equatable, Sendable {
    /// The phonemic transcription, between slashes: the slashed part of `/…/ […]` (R2-28).
    internal let ipa: String

    /// Its tags and raw tags.
    internal let tags: [String]

    /// The note of a US-tagged sound, kept as a usage tag (D-218), such as "in Italy".
    internal let usage: String?
}
