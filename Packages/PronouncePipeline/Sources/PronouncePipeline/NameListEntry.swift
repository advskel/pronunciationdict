/// One spelling of a ranked list, with its rank: a name of a name list (D-96), or a word of the
/// word frequency list (D-115).
internal struct NameListEntry: Equatable {
    /// The name or word, as the list writes it.
    internal let name: String

    /// Its rank; 1 is the most common, and two names can share a rank.
    internal let rank: Int

    /// How many people have it, with the Census's noise added; 0 for a list that gives no count,
    /// such as the word frequency list or a fixture's list (D-119).
    internal let count: Int
}
