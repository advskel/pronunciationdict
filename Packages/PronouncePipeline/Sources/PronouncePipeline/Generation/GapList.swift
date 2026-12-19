import PronounceKit

/// The lists of P-GEN-5, each named as its chunk files are (D-323).
internal enum GapList: String, Sendable {
    /// The 2020 Census's given names.
    case givenNames = "given-names"

    /// US places without an entry (D-315, D-316).
    case places = "places"

    /// The 2020 Census's surnames.
    case surnames = "surnames"

    /// Frequent words the dictionary lacks (D-317).
    case words = "words"

    /// The lists in P-GEN-5's order.
    internal static let ordered: [Self] = [.places, .surnames, .givenNames, .words]

    /// The kind of entry each list's lines and canaries are (D-319): places are `place`, the
    /// Census lists `name`, and the words `word`.
    internal var kind: EntryKind {
        switch self {
        case .places:
            .place

        case .surnames, .givenNames:
            .name

        case .words:
            .word
        }
    }
}
