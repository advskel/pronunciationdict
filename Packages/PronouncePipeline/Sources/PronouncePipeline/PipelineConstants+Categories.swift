import PronounceKit

/// The values of the end of the merge: possessives, words inside longer names, and the category
/// step (`05` §4, §4.1, D-399 to D-401).
extension PipelineConstants {
    /// P-MRG-1: the contractions that are never left out as possessives (REQ-MRG-11), with the
    /// apostrophe a merge key writes.
    internal static let contractions: Set<String> = [
        "he's", "here's", "how's", "it's", "let's", "she's", "that's", "there's", "this's",
        "what's", "when's", "where's", "who's", "why's",
    ]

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

    /// REQ-CAT-6: the most hidden lines of ordinary words in a chunk of spellings; the rest are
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
