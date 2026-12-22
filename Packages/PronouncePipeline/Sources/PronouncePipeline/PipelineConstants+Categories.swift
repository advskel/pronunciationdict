import PronounceKit

/// The values of the end of the merge: possessives, words inside longer names, and the category
/// step (`05` §4, §4.1, D-399 to D-401).
extension PipelineConstants {
    /// P-MRG-2: the fewest letters of a word cut out of a longer name (REQ-MRG-12).
    internal static let shortestInnerWord = 3

    /// P-SRCH-11: the popularity from which a name that only the AI answers give is listed
    /// (REQ-IDX-5, D-407).
    internal static let listedNamePopularity = 80

    /// REQ-MRG-12: what the detail of a word cut out of a longer name starts with, its spelling
    /// following.
    internal static let innerWordDetail = "part of "

    /// P-CAT-1: how many of the most popular search keys the AI pass is asked about, whatever
    /// their kind.
    internal static let popularSpellingsAsked = 20_000

    /// P-CAT-2: the lines of a category chunk, without its hidden lines.
    internal static let categoryChunkLines = 200

    /// P-CAT-3: the hidden lines of known kind in a category chunk.
    internal static let categoryHiddenLines = 10

    /// P-CAT-4: the fewest hidden lines that must be right in an accepted category chunk.
    internal static let categoryFewestRight = 8

    /// P-CAT-4: the largest share of a category chunk's lines that may fail.
    internal static let categoryLargestFailure = 0.10

    /// P-CAT-5: the longest description the AI pass gives, in characters.
    internal static let longestCategoryDetail = 60

    /// P-CAT-8: the longest of Wikidata's descriptions of a brand that is kept, in characters.
    internal static let longestBrandDetail = 100

    /// REQ-CAT-1, D-423: what shows that a brand's description on Wikidata speaks for the company:
    /// its own words for itself and its reader, and web addresses.
    internal static let companyWords: Set<String> = [
        "our", "we", "us", "your", "you", "http", "https", "www",
    ]

    /// P-CAT-9: the most pronunciations a question names.
    internal static let questionSounds = 6

    /// P-CAT-9: the most entries a question says the dictionary has already.
    internal static let questionEntries = 8

    /// REQ-MRG-3, D-417, D-427: the guides to people and places, whose pronunciation is of one
    /// bearer of a name.
    internal static let guides: Set<SourceCode> = [wikipedia, sayHow, voa]

    /// REQ-MRG-3, D-417: how many source families besides the guides must agree on a pronunciation
    /// for it to come before one that only a guide gives.
    internal static let agreeingFamilies = 2

    /// REQ-MRG-3, D-426: the sources that give the most common pronunciation first.
    ///
    /// In CMUdict and AmEPD a name's first is often a machine's guess and its second the
    /// correction (*Raul*, *Grier*), and Moby gives each on a line of its own.
    internal static let sourcesByUse: Set<SourceCode> = [
        override, wikipedia, sayHow, voa, misakiGold, misakiSilver, wiktionary, generated,
    ]

    /// REQ-CAT-4, D-425: how many source families must give a spelling a sound for an answer's
    /// person to have it against the person's own entry.
    internal static let attestingFamilies = 3

    /// REQ-CAT-5, D-421: the words of a description that tell of a thing in the sky, whose article
    /// does not join the common noun it is named after: *Dorado* the constellation.
    internal static let skyWords: Set<String> = [
        "asteroid", "constellation", "moon", "planet", "star",
    ]

    /// REQ-CAT-2: the most meanings one answer gives.
    internal static let mostMeanings = 4

    /// REQ-CAT-2: the folder of the accepted answers, in git.
    internal static let categoriesFolder = "data/categories"

    /// The folder of the fixture's own accepted answers, in the fixture's folder (D-119).
    internal static let fixtureCategories = "categories"

    /// The source code of Wikidata's descriptions of the brands and businesses (REQ-CAT-1,
    /// D-399).
    internal static let wikidataBrandFacts = SourceCode(rawValue: "wikidata_brand_facts")

    /// REQ-CAT-6: the file that gives one name to each series.
    internal static let seriesFile = "series.tsv"

    /// P-CAT-3: the most hidden lines of ordinary words in a chunk of spellings; the rest are
    /// names of known kind.
    internal static let categoryHiddenWords = 5

    /// REQ-CAT-6: the fewest source families that give an ordinary word that may be a hidden
    /// line.
    internal static let hiddenWordFamilies = 3

    /// REQ-CAT-6: the folder of category chunks waiting for answers, not in git.
    internal static let categoryWorkFolder = "data/work/categories"

    /// REQ-CAT-6: what follows a chunk's name in the file of its questions, hidden lines
    /// included.
    internal static let questionsSuffix = ".questions.jsonl"

    /// REQ-CAT-6: the lines of known kind that `build` writes, to hide in chunks.
    internal static let categoryControlsPath = "data/out/category-controls.jsonl"

    /// REQ-CAT-3: the lines no accepted answer covers, which `build` writes.
    internal static let uncategorizedPath = "data/out/uncategorized.jsonl"
}
