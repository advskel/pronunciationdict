import PronounceKit

/// The lists of US natural features, food and drink, fiction and myth, and notable people's
/// names that `gaps` reads from Wikidata (D-389).
extension PipelineConstants {
    /// The source code of Wikidata's US natural features, parks, and counties (D-389).
    internal static let wikidataUSFeatures = SourceCode(rawValue: "wikidata_us_features")

    /// The source code of Wikidata's dishes, drinks, grape varieties, and distilleries (D-389).
    internal static let wikidataFood = SourceCode(rawValue: "wikidata_food")

    /// The source code of Wikidata's fictional characters and places, deities, and mythical
    /// beings (D-389).
    internal static let wikidataFiction = SourceCode(rawValue: "wikidata_fiction")

    /// The source code of the given names and family names of Wikidata's people (D-389).
    internal static let wikidataNames = SourceCode(rawValue: "wikidata_names")

    /// D-470: what Wikidata says of its people's names, for the list `world-names`.
    internal static let wikidataPeople = SourceCode(rawValue: "wikidata_people")

    /// D-470: the names in Latin letters that `import wiktionary` writes for `world-names`.
    internal static let namesPath = "\(workFolder)/wiktionary.names.txt"

    /// D-470: the most words of a name in `world-names`.
    internal static let nameMostWords = 3

    /// P-GEN-12: the fewest letters of a word of a person's name that can be a name.
    internal static let nameWordFewestLetters = 3

    /// P-GEN-12: the fewest people whose name has a word, for it to be asked about.
    internal static let fewestPeopleWithWord = 2

    /// P-GEN-12: the share of a country's people with a family name from which Wikidata's family
    /// names are taken to be all there are.
    internal static let familyNamesKnown = 0.4

    /// D-389: the most words a label may have once its generic words are dropped.
    internal static let labelMostWords = 3

    /// D-389: the fewest letters of a word of capitals only that leaves a label out
    /// (*Chianti DOCG*); a single capital, as in *Marie C*, does not.
    internal static let labelCapitalsFewest = 2

    /// D-389: the marks a label may hold besides letters and spaces: apostrophes, the ʻokina
    /// (D-164), the hyphen, and the period.
    internal static let labelMarks: Set<Character> = ["'", "\u{2019}", "\u{02BB}", "-", "."]

    /// D-389: the word a food label may end with, which is dropped ("Talisker distillery" is
    /// *Talisker*), in small letters.
    internal static let foodDroppedEndings: Set<String> = ["distillery"]

    /// D-389: the generic words a feature's label may begin with, which are dropped ("Lake Pend
    /// Oreille" is *Pend Oreille*), in small letters; the longest that matches is dropped.
    internal static let featureLeadingWords = [
        "middle fork", "north fork", "south fork", "east fork", "west fork", "isle of", "lake",
        "mount", "mt.", "cape",
    ]

    /// D-389: the generic words a feature's label may end with, which are dropped ("Wakulla
    /// County" is *Wakulla*), in small letters; the longest that matches is dropped.
    internal static let featureTrailingWords = [
        "national park and preserve", "national park", "national forest", "national preserve",
        "city and borough", "census area", "mountains", "reservoir", "peninsula", "caverns",
        "borough", "glacier", "volcano", "islands", "county", "parish", "canyon", "valley",
        "lagoon", "desert", "island", "strait", "harbor", "river", "creek", "lakes", "range",
        "falls", "sound", "butte", "inlet", "ridge", "mountain", "lake", "peak", "hill", "hills",
        "bay", "cave", "mesa", "pass",
    ]
}
