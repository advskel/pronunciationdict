/// What the second pass found of a source word: its first transcription and its romanizations
/// (D-148, D-149).
internal struct WiktionarySourceWord: Sendable {
    /// The first transcription of its first entry that has one, with its delimiters.
    internal var ipa: String?

    /// The romanizations its entries give.
    internal var romanizations: [String]

    /// Every transcription of its entries, in order, for a Japanese word, whose characters can have
    /// several readings; none for one of another language.
    internal var readings: [String] = []
}
