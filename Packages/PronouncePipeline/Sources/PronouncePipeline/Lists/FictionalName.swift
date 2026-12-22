/// One fictional or mythical name of D-403's lists.
internal struct FictionalName: Hashable, Sendable {
    /// The name, cleaned as D-389's labels are.
    internal let text: String

    /// The series it comes from; no text for a mythical name.
    internal let series: String

    /// How many Wikipedia editions have an article on it; 0 for a name of another list.
    internal let editions: Int

    /// Whether it is a Pokémon species, which gains its series whatever its editions
    /// (P-CAT-6).
    internal let isSpecies: Bool
}
