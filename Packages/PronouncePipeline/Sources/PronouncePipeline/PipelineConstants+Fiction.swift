import PronounceKit

/// The lists of fictional names (`08` §2, D-403).
extension PipelineConstants {
    /// The source code of Wikidata's items with a narrative universe.
    internal static let wikidataUniverses = SourceCode(rawValue: "wikidata_universes")

    /// The source code of Wikidata's Pokémon species.
    internal static let wikidataPokemon = SourceCode(rawValue: "wikidata_pokemon")

    /// The source code of MTGJSON's card types, whose planes, planeswalkers, and creature types
    /// are names of Magic: The Gathering.
    internal static let mtgjsonTypes = SourceCode(rawValue: "mtgjson_types")

    /// The series of the Pokémon species.
    internal static let pokemonSeries = "Pokémon"

    /// The series of MTGJSON's names.
    internal static let magicSeries = "Magic: The Gathering"

    /// D-403: the types of MTGJSON whose subtypes are names.
    internal static let magicTypes = ["plane", "planeswalker", "creature"]

    /// D-403: the table that gives each universe its series and says which of its names count.
    internal static let seriesTablePath = "data/fictional-series.tsv"

    /// D-403: the names listed by hand for series Wikidata covers thinly.
    internal static let fictionalNamesPath = "data/fictional-names.tsv"

    /// D-403: the fewest Wikipedia editions of a name whose series is not a big one.
    internal static let fictionalNameEditions = 1

    /// P-CAT-6: the fewest Wikipedia editions from which a one-word name the dictionary already
    /// has gains a `fiction` meaning (REQ-CAT-7).
    internal static let knownFictionEditions = 10

    /// How many characters the ending of a possessive has: its apostrophe and its s.
    internal static let possessiveEndingLetters = 2

    /// The fewest letters of a word of a fictional name that is asked.
    internal static let fictionalWordFewestLetters = 2
}
