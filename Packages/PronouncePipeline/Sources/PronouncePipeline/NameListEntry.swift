/// One name of a name list, with its rank and how many people have it (D-96).
internal struct NameListEntry: Equatable {
    /// The name, as the Census writes it.
    internal let name: String

    /// Its rank; 1 is the most common, and two names can share a rank.
    internal let rank: Int

    /// How many people have it, with the Census's noise added.
    internal let count: Int
}
