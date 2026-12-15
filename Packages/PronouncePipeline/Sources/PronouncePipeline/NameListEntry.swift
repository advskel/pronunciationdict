/// One spelling of a ranked list, with its rank: a name of a name list (D-96), or a word of the
/// word frequency list (D-115).
///
/// A Census list's counts are not kept: nothing uses them (R1-54).
internal struct NameListEntry: Equatable {
    /// The name or word, as the list writes it.
    internal let name: String

    /// Its rank; 1 is the most common, and two names can share a rank.
    internal let rank: Int
}
