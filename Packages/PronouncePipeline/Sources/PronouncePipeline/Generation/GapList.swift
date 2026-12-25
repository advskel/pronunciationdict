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

    /// The words of fictional names, each with its series (D-403).
    case fictionalNames = "fictional-names"

    /// Wikidata's dishes, drinks, grape varieties, and distilleries (D-389).
    case food = "food"

    /// The 2020 Census's given names.
    case givenNames = "given-names"

    /// Wiktionary's headwords the dictionary lacks, from the file `compare` writes (D-446).
    case headwords = "headwords"

    /// The given names and family names of Wikidata's people (D-389).
    case notableNames = "notable-names"

    /// US places without an entry (D-315, D-316).
    case places = "places"

    /// The 2020 Census's surnames.
    case surnames = "surnames"

    /// Frequent words the dictionary lacks (D-317).
    case words = "words"

    /// Names from around the world (D-470).
    case worldNames = "world-names"

    /// The lists in P-GEN-5's order.
    internal static let ordered: [Self] = [
        .places, .surnames, .givenNames, .words, .drugs, .brands, .features, .food, .fiction,
        .notableNames, .fictionalNames, .headwords, .worldNames,
    ]

    /// The kind of entry each list's lines and canaries are (D-319): places and features are
    /// `place`, the Census lists and the notable names `name`, and the words, drugs, brands,
    /// food, and fiction `word` (D-386, D-389); the headwords are `word` but for those the
    /// file calls names (D-446).
    internal var kind: EntryKind {
        switch self {
        case .places, .features:
            .place

        case .surnames, .givenNames, .notableNames, .worldNames:
            .name

        case .words, .drugs, .brands, .food, .fiction, .headwords:
            .word

        case .fictionalNames:
            .fiction
        }
    }

    /// The kinds of entry the list's canaries may be: its own, and for the fictional names, few
    /// of which two source families give, mythical and ordinary names too (REQ-GEN-2, D-403).
    internal var canaryKinds: [EntryKind] {
        self == .fictionalNames ? [.fiction, .myth, .name] : [kind]
    }

    /// The kinds of canary picked first, `GapsRunner` saying how many, when the list has others
    /// too: in the fictional names, `fiction` and `myth` (REQ-GEN-2, D-423), and in the
    /// headwords `name`, as many as its share of names asks (D-446).
    internal var firstCanaryKinds: [EntryKind] {
        switch self {
        case .fictionalNames:
            [.fiction, .myth]

        case .headwords:
            [.name]

        default:
            []
        }
    }

    /// The kinds an answer to a line may have (REQ-GEN-4, D-318): for a line with a context, a
    /// `place`, or in the fictional names `fiction`; for one without, a `word`, a `name`, or a
    /// `myth`, since every list has a god or two; but a line of `world-names` is a `name` (D-470).
    ///
    /// - Parameter hasContext: Whether the line has a context.
    /// - Returns: The kinds.
    internal func answerKinds(hasContext: Bool) -> Set<EntryKind> {
        guard self != .worldNames else {
            return [.name]
        }
        guard hasContext else {
            return [.word, .name, .myth]
        }
        return self == .fictionalNames ? [.fiction] : [.place]
    }
}
