/// One spelling of a ranked list, with its rank: a name of a name list (D-96), or a word of the
/// word frequency list (D-115).
///
/// Of a Census list's counts only the share of a last name's bearers who are Asian is kept, which
/// says whether a name is mainly Chinese (REQ-MRG-14); nothing uses the others (R1-54).
internal struct NameListEntry: Equatable {
    /// The name or word, as the list writes it.
    internal let name: String

    /// Its rank; 1 is the most common, and two names can share a rank.
    internal let rank: Int

    /// The share, from 0 to 1, of the people with this last name who gave Asian, Native Hawaiian,
    /// or Other Pacific Islander alone as their race (REQ-MRG-14, D-487); nil where the list has
    /// none.
    internal var asianShare: Double?
}
