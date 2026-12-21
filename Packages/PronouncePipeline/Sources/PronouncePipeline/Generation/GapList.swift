import PronounceKit

/// The lists of P-GEN-5, each named as its chunk files are (D-323).
internal enum GapList: String, Sendable {
    /// Wikidata's brands and businesses (D-386).
    case brands = "brands"

    /// The words of the FDA's approved drugs (D-386).
    case drugs = "drugs"

    /// Wikidata's US natural features, parks, and counties (D-389).
    case features = "features"

    /// Wikidata's fictional characters and places, deities, and mythical beings (D-389).
    case fiction = "fiction"

    /// Wikidata's dishes, drinks, grape varieties, and distilleries (D-389).
    case food = "food"

    /// The 2020 Census's given names.
    case givenNames = "given-names"

    /// The given names and family names of Wikidata's people (D-389).
    case notableNames = "notable-names"

    /// US places without an entry (D-315, D-316).
    case places = "places"

    /// The 2020 Census's surnames.
    case surnames = "surnames"

    /// Frequent words the dictionary lacks (D-317).
    case words = "words"

    /// The lists in P-GEN-5's order.
    internal static let ordered: [Self] = [
        .places, .surnames, .givenNames, .words, .drugs, .brands, .features, .food, .fiction,
        .notableNames,
    ]

    /// The kind of entry each list's lines and canaries are (D-319): places and features are
    /// `place`, the Census lists and the notable names `name`, and the words, drugs, brands,
    /// food, and fiction `word` (D-386, D-389).
    internal var kind: EntryKind {
        switch self {
        case .places, .features:
            .place

        case .surnames, .givenNames, .notableNames:
            .name

        case .words, .drugs, .brands, .food, .fiction:
            .word
        }
    }
}
