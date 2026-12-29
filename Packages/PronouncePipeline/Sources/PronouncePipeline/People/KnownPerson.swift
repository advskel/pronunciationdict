/// A well-known person whose full name is asked (D-495).
internal struct KnownPerson: Equatable, Sendable {
    /// The name that is asked.
    internal let name: String

    /// Wikidata's label, the context of the person's entry: the name, or the name and a title
    /// with a number, *Arthur Wellesley, 1st Duke of Wellington* (D-526).
    internal let label: String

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
