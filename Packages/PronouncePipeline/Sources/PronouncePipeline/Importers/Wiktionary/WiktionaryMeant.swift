/// The word that a sense of a Wiktionary entry is another way to write, as `alt_of` names it.
internal struct WiktionaryMeant: Decodable, Sendable {
    /// The word.
    internal let word: String?
}
