/// A well-known person whose full name is asked (D-495).
internal struct KnownPerson: Equatable, Sendable {
    /// The name.
    internal let name: String

    /// Wikidata's English description, or empty when it has none (D-406).
    internal let about: String

    /// The countries of citizenship, in the order of the file, each once and at most P-GEN-13's
    /// number for a person, for the model.
    internal let countries: [String]

    /// How many Wikipedias have an article about the person.
    internal let articles: Int

    /// The part of the world the countries are in.
    internal let area: WorldArea
}
