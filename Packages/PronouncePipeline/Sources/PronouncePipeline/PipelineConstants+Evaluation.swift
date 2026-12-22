import PronounceFallback

/// The evaluation set's file, its parameters, and the folder of results (`08` §3).
extension PipelineConstants {
    /// The evaluation set, from the repository's root (REQ-EVAL-1).
    internal static let evaluationSetPath = "data/eval/testset.jsonl"

    /// The folder of kept results, from the repository's root; each run writes a folder named
    /// for its date (REQ-EVAL-4).
    internal static let evaluationResultsFolder = "data/eval/results"

    /// P-EVAL-1: the fewest items the evaluation set holds.
    internal static let smallestEvaluationSet = 300

    /// P-EVAL-2: the fewest Massachusetts place names.
    internal static let fewestMassachusettsPlaces = 60

    /// P-EVAL-2: the fewest other US place names.
    internal static let fewestUSPlaces = 40

    /// P-EVAL-2: the fewest people with a stated pronunciation of their own name.
    internal static let fewestOwnNames = 50

    /// P-EVAL-2: the fewest surnames and given names.
    internal static let fewestNames = 50

    /// P-EVAL-2: the fewest slang words.
    internal static let fewestSlang = 30

    /// P-EVAL-2: the fewest loanwords.
    internal static let fewestLoanwords = 40

    /// P-EVAL-2: the fewest same-spelling words.
    internal static let fewestSameSpellings = 30

    /// P-EVAL-2: the fewest fictional names (D-403).
    internal static let fewestFictionalNames = 40

    /// P-EVAL-2: the fewest items of each category, in the order the report lists them.
    internal static let evaluationFloors: [(category: EvaluationCategory, floor: Int)] = [
        (.massachusettsPlace, fewestMassachusettsPlaces),
        (.usPlace, fewestUSPlaces),
        (.ownName, fewestOwnNames),
        (.name, fewestNames),
        (.slang, fewestSlang),
        (.loanword, fewestLoanwords),
        (.sameSpelling, fewestSameSpellings),
        (.fictionalName, fewestFictionalNames),
    ]

    /// The fewest sources each accepted pronunciation is checked against (D-287).
    internal static let evaluationSources = 2

    /// The fewest sources of a loanword's original-language pronunciation (D-287).
    internal static let evaluationOriginalSources = 1

    /// The fewest pronunciations of a same-spelling word (D-289).
    internal static let sameSpellingPronunciations = 2

    /// The places of the dictionary's own sources, by host and path, which may not check an
    /// item (D-287): Wikipedia, Wiktionary and its extract, Say How?, VOA's guide, Misaki,
    /// CMUdict, AmEPD, and Moby, with the raw file links `data/sources.json` gives for them.
    internal static let dictionarySourceSites = [
        "wikipedia.org", "wiktionary.org", "kaikki.org",
        "loc.gov/nls/who-we-are/guidelines-and-specifications/say-how", "pronounce.voanews.com",
        "github.com/hexgrad/misaki", "raw.githubusercontent.com/hexgrad/misaki",
        "huggingface.co/hexgrad", "github.com/cmusphinx", "raw.githubusercontent.com/cmusphinx",
        "speech.cs.cmu.edu", "github.com/rhdunn/amepd", "raw.githubusercontent.com/rhdunn/amepd",
        "gutenberg.org/ebooks/3205", "gutenberg.org/files/3205", "gutenberg.org/cache/epub/3205",
        "gutenberg.pglaf.org/3/2/0/3205",
    ]

    /// The engines `evaluate --engine` runs on the Mac (REQ-EVAL-2, REQ-FB-10): only the small
    /// model, since Apple's model's answers for the evaluation are made on an iPhone (D-272).
    internal static let evaluationMacEngines = [SmallModelEngine.code.rawValue]
}

/// The groups of the evaluation report: the names and the sources compared (D-296, D-298).
extension PipelineConstants {
    /// P-EVAL-4's "names": the four name categories taken together (D-298).
    internal static let evaluationNameCategories: Set<EvaluationCategory> = [
        .massachusettsPlace, .usPlace, .ownName, .name,
    ]

    /// The sources whose order is in question, compared item by item in the report (D-296,
    /// REQ-EVAL-5).
    internal static let evaluationHeadToHead: [(first: String, second: String)] = [
        ("wiktionary", "cmudict")
    ]
}
