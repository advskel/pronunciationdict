import PronounceKit

/// The values of `docs/spec/00-parameters.md` and the fixed names of `05` that the pipeline uses,
/// each cited by its ID (REQ-ARCH-6).
internal enum PipelineConstants {
    /// P-SRC: Misaki's gold dictionary, which is case-aware.
    internal static let misakiGold = SourceCode(rawValue: "misaki_gold")

    /// P-SRC: Misaki's silver dictionary, which is not case-aware.
    internal static let misakiSilver = SourceCode(rawValue: "misaki_silver")

    /// P-SRC: AmEPD, which is not case-aware.
    internal static let amepd = SourceCode(rawValue: "amepd")

    /// P-SRC: CMUdict, which is not case-aware.
    internal static let cmudict = SourceCode(rawValue: "cmudict")

    /// The 2020 Census's last names (`05` §2, D-96).
    ///
    /// A manifest code, not a P-SRC code: the list carries no pronunciations and has no rank.
    internal static let censusLastNames = SourceCode(rawValue: "census_last_names")

    /// The 2020 Census's first names (`05` §2, D-96).
    ///
    /// A manifest code, not a P-SRC code.
    internal static let censusFirstNames = SourceCode(rawValue: "census_first_names")

    /// The word frequency list, wordfreq's English list (D-115).
    ///
    /// A manifest code, not a P-SRC code: the list carries no pronunciations. Every list's code
    /// is a `SourceCode`, as the Census lists' are (R1-42).
    internal static let wordFrequency = SourceCode(rawValue: "word_frequency")

    /// The report's test list of 2000 Census surnames (D-116); never in the dictionary.
    internal static let testSurnames = SourceCode(rawValue: "test_surnames")

    /// The report's test list of Social Security given names (D-116); never in the dictionary.
    internal static let testGivenNames = SourceCode(rawValue: "test_given_names")

    /// The report's test lists of US cities and Massachusetts places (D-116); never in the
    /// dictionary.
    internal static let testCities = SourceCode(rawValue: "test_cities")

    /// The lists the merge uses, which get rows in the `source` table after the pronunciation
    /// sources (D-117), the Census list of places among them since the build orders places by
    /// it (D-362), Wikidata's descriptions of brands and of well-known people, which cards show
    /// (D-399, D-495), and the names that OpenAlex and JMnedict add (D-496).
    internal static let mergeLists = [
        censusLastNames, censusFirstNames, wordFrequency, usPlaces, wikidataBrandFacts,
        wikidataKnown, jmnedict, openAlex,
    ]

    /// D-117: the rank of the first list the merge uses in the `source` table, after P-SRC's
    /// last.
    internal static let firstListRank = 14

    /// How many rows of `notesCoverage` the report still compares: the notes' slang and
    /// loanword lists are lost, so those two rows measure the evaluation set's instead and are
    /// not compared (D-116).
    internal static let notesLists = 7

    /// The design notes' coverage figures (§5 there), as the notes write them (REQ-OUT-3, D-116).
    ///
    /// For each of the nine test lists in order: Misaki only, CMUdict only, and all five, in
    /// percent. They are shown beside the build's own figures and never computed with.
    internal static let notesCoverage = [
        ["88.0", "98.7", "99.1"], ["54.5", "66.8", "80.4"], ["27.0", "99.5", "99.6"],
        ["8.4", "37.4", "39.8"], ["24.1", "63.3", "66.0"], ["38.2", "61.7", "65.7"],
        ["53.0", "73.8", "80.2"], ["55.6", "33.3", "87.0"], ["84.0", "45.7", "97.5"],
    ]

    /// The override list, from the repository's root (`05` §3).
    internal static let overridesPath = "data/overrides.jsonl"

    /// The two sources each line of the override list was checked against, from the
    /// repository's root (D-182).
    internal static let overrideEvidencePath = "data/overrides-sources.tsv"

    /// The columns of the override list's evidence file, in order (D-182).
    internal static let overrideEvidenceColumns = [
        "spelling", "kind", "context", "pronunciations", "source_1", "link_1", "says_1",
        "source_2", "link_2", "says_2", "checked", "notes",
    ]

    /// What joins a line's pronunciations in its evidence row (D-182).
    internal static let overrideEvidenceSeparator = ", "

    /// The sources of which a line may have at most one (D-182).
    internal static let overrideWikis: Set<String> = ["Wikipedia", "Wiktionary"]

    /// How a link of the evidence file begins (D-182).
    internal static let overrideLinkPrefix = "https://"

    /// REQ-OUT-3: the five dictionaries the design notes measured together, their "all five".
    internal static let measuredDictionaries: [SourceCode] = [
        misakiGold, misakiSilver, wiktionary, amepd, cmudict,
    ]

    /// The dictionary the build writes, from the repository's root (REQ-DB-9).
    internal static let dictionaryPath = "App/Resources/dictionary.sqlite"

    /// The build's report, from the repository's root (REQ-OUT-2).
    internal static let reportPath = "data/out/report.md"

    /// The full list of disagreements, from the repository's root (D-118).
    internal static let disagreementsPath = "data/out/disagreements.tsv"

    /// The entries that the merge's last step spells otherwise, from the repository's root
    /// (REQ-OUT-2, D-508).
    internal static let accentsPath = "data/out/accents.tsv"

    /// The fixture's folder, from the repository's root (D-119).
    internal static let fixturesFolder = "data/fixtures"

    /// The fixture's own manifest, in its folder (D-123).
    internal static let fixtureManifest = "sources.json"

    /// The fixture dictionary, in its folder (D-119).
    internal static let fixtureDictionary = "dictionary.sqlite"

    /// The extension of a fixture's ranked list (D-119).
    internal static let rankedListExtension = "tsv"

    /// The source manifest, from the repository's root (REQ-SRC-1).
    internal static let manifestPath = "data/sources.json"

    /// The downloads, one folder for each source (`02` §3, REQ-IMP-3).
    internal static let rawFolder = "data/raw"

    /// The importers' output (`02` §3, `05` §1).
    internal static let workFolder = "data/work"

    /// The extension of a file of records (`04` §2).
    internal static let recordsExtension = "jsonl"

    /// The ending of a log of rejected rows (REQ-IMP-2).
    internal static let rejectsSuffix = ".rejects.tsv"

    /// The ending of the list of A-6's check (D-88).
    internal static let flapCheckSuffix = ".flaps.tsv"

    /// The User-Agent of every request (REQ-SRC-4): the tool and its version, and as contact the
    /// public repository's URL (D-210) and the owner's GitHub no-reply address, which every
    /// commit carries already (D-154).
    internal static let userAgent =
        "pronounce-pipeline/1.0 (+https://github.com/advskel/pronunciationdict; "
        + "70663321+advskel@users.noreply.github.com)"

    /// `05` table 3.1 (REQ-IMP-4, D-165): the letters that can begin each first sound, matched on
    /// a candidate's search key; w also begins with j and hu (D-175).
    internal static let firstLetters: [String: [String]] = [
        "p": ["p"], "b": ["b"], "t": ["t", "pt"], "d": ["d"], "k": ["k", "c", "q"], "ɡ": ["g"],
        "f": ["f", "ph"], "v": ["v", "w"], "θ": ["th"], "ð": ["th"],
        "s": ["s", "ce", "ci", "cy", "ps", "ts"], "z": ["z", "x", "cz"], "ʃ": ["s", "ch", "x"],
        "ʒ": ["z", "j", "g"], "h": ["h", "j", "g", "x", "wh"],
        "tʃ": ["ch", "ce", "ci", "cz", "tch", "q"], "dʒ": ["j", "g", "dj", "dzh"], "m": ["m"],
        "n": ["n", "kn", "gn", "mn", "pn"], "ŋ": ["n"], "l": ["l"], "ɹ": ["r", "wr"],
        "j": ["y", "j", "u", "eu", "ew"], "w": ["w", "o", "u", "j", "hu"],
        "i": ["e", "i", "y", "ae", "oe"],
        "ɪ": ["i", "e", "y"], "eɪ": ["a", "e"], "ɛ": ["e", "a"], "æ": ["a"], "ɑ": ["a", "o"],
        "ɔ": ["o", "a"], "oʊ": ["o", "au", "eau"], "ʊ": ["u", "o"], "u": ["u", "o"],
        "ʌ": ["u", "o"], "ə": ["a", "e", "i", "o", "u", "y"], "ɚ": ["a", "e", "i", "o", "u", "y"],
        "aɪ": ["i", "y", "e", "a"], "aʊ": ["a", "o"], "ɔɪ": ["o"], "ɝ": ["e", "i", "u", "o", "y"],
    ]

    /// `05` table 3.1: the letter that may stand before a vowel's letters (*honest*, *heir*).
    internal static let silentLetterBeforeVowel = "h"

    /// REQ-IMP-4: the vowel letters, whose runs are counted (D-165).
    internal static let vowelLetters: Set<Character> = ["a", "e", "i", "o", "u", "y"]

    /// REQ-IMP-4: how far a candidate's count of vowel-letter groups may be from the syllables.
    internal static let vowelGroupTolerance = 1

    /// P-SRC: the override list (rank 1).
    internal static let override = SourceCode.override

    /// P-SRC: the AI answers made in bulk, whose pronunciations alone are labeled `ai`
    /// (REQ-MRG-4, REQ-MRG-9).
    internal static let generated = SourceCode.generated

    /// The table of pinyin syllables, "Pinyin rules", which has no file and no records
    /// (REQ-MRG-14).
    internal static let pinyin = SourceCode.pinyin

    /// P-SRC: Wikipedia, whose code is PronounceKit's, since the app reads it too (D-354).
    internal static let wikipedia = SourceCode.wikipedia

    /// P-SRC: Say How, from the Library of Congress.
    internal static let sayHow = SourceCode(rawValue: "sayhow")

    /// P-SRC: the VOA Pronunciation Guide.
    internal static let voa = SourceCode(rawValue: "voa")

    /// P-SRC: Wiktionary.
    internal static let wiktionary = SourceCode(rawValue: "wiktionary")

    /// P-SRC: Moby Pronunciator II.
    internal static let moby = SourceCode(rawValue: "moby")

    /// P-SRC: Wikidata's native spellings of names, which come with no sound (D-475).
    internal static let wikidata = SourceCode(rawValue: "wikidata")

    /// P-ENT-8: the native spellings a `name` keeps in one language.
    internal static let spellingsOfLanguage = 3

    /// P-ENT-8: the smallest share of a language's bearers that a native spelling is kept with.
    internal static let fewestBearersShare = 0.1

    /// P-ENT-9: the languages a `name` keeps native forms in.
    internal static let languagesOfName = 3

    /// The sources pinned by a snapshot that cannot be downloaded again: Wikipedia's crawl
    /// (D-155), M1's archives of the two respelling sources, `sayhow` and `voa` (D-170), and what
    /// Wikipedia says about the described entries (REQ-REV-8).
    internal static let snapshotSources: Set<SourceCode> = [
        wikipedia, sayHow, voa, wikipediaEvidence,
    ]

    /// P-SRC: the sources in rank order; the first has rank 1.
    internal static let sourcesByRank: [SourceCode] = [
        override, wikipedia, sayHow, voa, misakiGold, misakiSilver, wiktionary, amepd, cmudict,
        moby, wikidata, generated, pinyin,
    ]

    /// P-SRC: the family of CMUdict and of AmEPD, which is made from it.
    internal static let cmuFamily = "cmu"

    /// P-SRC: the family of each source; a source not listed is a family of its own.
    internal static let families: [SourceCode: String] = [
        misakiGold: "misaki", misakiSilver: "misaki", amepd: cmuFamily, cmudict: cmuFamily,
    ]

    /// P-SRC: the sources that give no capital letters.
    internal static let sourcesWithoutCapitals: Set<SourceCode> = [misakiSilver, amepd, cmudict]

    /// P-CONF-3: Wikipedia's confidence alone, measured (D-306).
    internal static let wikipediaConfidence = 0.85

    /// P-CONF-3: the confidence alone of Misaki gold and silver, Wiktionary, Moby, and the AI
    /// answers, measured and capped at P-CONF-2 (D-306), and of the pinyin table (D-485).
    internal static let measuredHighConfidence = 0.90

    /// P-CONF-3: the confidence alone of AmEPD and CMUdict, measured (D-306).
    internal static let dictionaryConfidence = 0.80

    /// P-CONF-3: the confidence alone of Say How (the Library of Congress) and of VOA, which
    /// answers too few items to measure and keeps its value (D-306).
    internal static let respellingConfidence = 0.60

    /// P-CONF-3: the confidence of a source with no value of its own.
    internal static let generatedConfidence = measuredHighConfidence

    /// P-CONF-3: each source's confidence when its family is alone; the override list's is
    /// P-CONF-1.
    internal static let confidences: [SourceCode: Double] = [
        override: overrideConfidence, wikipedia: wikipediaConfidence,
        sayHow: respellingConfidence, voa: respellingConfidence,
        misakiGold: measuredHighConfidence, misakiSilver: measuredHighConfidence,
        wiktionary: measuredHighConfidence, amepd: dictionaryConfidence,
        cmudict: dictionaryConfidence, moby: measuredHighConfidence,
        generated: measuredHighConfidence, pinyin: measuredHighConfidence,
    ]

    /// P-SRC and P-CONF-3: each source's profile.
    internal static let sourceProfiles: [SourceCode: SourceProfile] = Dictionary(
        uniqueKeysWithValues: sourcesByRank.enumerated().map { index, source in
            let profile = SourceProfile(
                rank: index + 1,
                family: families[source] ?? source.rawValue,
                isCaseAware: !sourcesWithoutCapitals.contains(source),
                confidence: confidences[source] ?? generatedConfidence
            )
            return (source, profile)
        })

    /// P-CONF-1: the confidence when the override list is among the sources.
    internal static let overrideConfidence = 1.00

    /// P-CONF-2: the confidence when two or more source families agree.
    internal static let agreementConfidence = 0.90

    /// P-SRCH-7: the popularity from rank 1.
    internal static let topPopularity = Double(PopularityScale.range.upperBound)

    /// P-SRCH-7: how much popularity each power of ten in a rank takes away.
    internal static let popularityPerDecade = 42.0

    /// P-SRCH-7: the lowest popularity, which is also the figure with no data.
    internal static let lowestPopularity = PopularityScale.range.lowerBound

    /// P-SRCH-7: the figure of a `place`, `person`, `organization`, or `topic` entry.
    internal static let specificPopularity = 64

    /// P-ENT-7: the prefixes after which a `name` that no case-aware source spells takes a
    /// capital (D-107); the first two only at the start of a word.
    internal static let namePrefixesAtStart = ["o'", "d'"]

    /// P-ENT-7: the prefix Mc, after which a name takes a capital (D-107).
    internal static let namePrefixMc = "mc"

    /// REQ-ENT-6: the detail of a name the surname list knows.
    internal static let surnameDetail = "surname"

    /// REQ-ENT-6: the detail of a name the given-name list knows.
    internal static let givenNameDetail = "given name"

    /// REQ-ENT-6, D-113: the detail of a name both lists know.
    internal static let bothNamesDetail = "surname and given name"

    /// The text that separates a place from its region in a context, as in "Peabody,
    /// Massachusetts" (P-ENT-5, REQ-IDX-1, D-114).
    internal static let regionSeparator = ", "

    /// The state whose name is also a country's (REQ-IDX-1, D-518).
    internal static let stateAndCountry = "Georgia"

    /// How the name of a fort begins, and of the towns that grew from one (REQ-IDX-1, D-521).
    internal static let fort = "Fort "

    /// The short way to write it.
    internal static let shortFort = "Ft "

    /// Places whose names hold a state's and are not in it (REQ-IDX-1, D-518).
    internal static let placesNamedAsStates = [
        "Baja California", "Baltimore/Washington", "Washington, D.C.",
    ]

    /// P-KEY-4: the postal abbreviation of each US state and of the District of Columbia, by the
    /// name a context gives it.
    internal static let postalAbbreviations: [String: String] = [
        "Alabama": "AL", "Alaska": "AK", "Arizona": "AZ", "Arkansas": "AR", "California": "CA",
        "Colorado": "CO", "Connecticut": "CT", "Delaware": "DE", "District of Columbia": "DC",
        "Florida": "FL", "Georgia": "GA", "Hawaii": "HI", "Idaho": "ID", "Illinois": "IL",
        "Indiana": "IN", "Iowa": "IA", "Kansas": "KS", "Kentucky": "KY", "Louisiana": "LA",
        "Maine": "ME", "Maryland": "MD", "Massachusetts": "MA", "Michigan": "MI",
        "Minnesota": "MN", "Mississippi": "MS", "Missouri": "MO", "Montana": "MT",
        "Nebraska": "NE", "Nevada": "NV", "New Hampshire": "NH", "New Jersey": "NJ",
        "New Mexico": "NM", "New York": "NY", "North Carolina": "NC", "North Dakota": "ND",
        "Ohio": "OH", "Oklahoma": "OK", "Oregon": "OR", "Pennsylvania": "PA",
        "Rhode Island": "RI", "South Carolina": "SC", "South Dakota": "SD", "Tennessee": "TN",
        "Texas": "TX", "Utah": "UT", "Vermont": "VT", "Virginia": "VA", "Washington": "WA",
        "West Virginia": "WV", "Wisconsin": "WI", "Wyoming": "WY",
    ]

    // R2: the Wiktionary importer's values (D-200, D-219).

    /// D-200: how many syllables short of a headword's vowel-letter groups, or more, reject a
    /// Wiktionary pronunciation with fewer words than the headword.
    internal static let phraseSyllableShortfall = 2

    /// P-SRC-1 (D-219): Wiktionary's language codes for an original that are not the BCP 47 code
    /// of the language its entries are under, with that code.
    internal static let wiktionaryLanguageCodes: [String: String] = [
        "cmn": "zh", "nan-hbl": "nan",
    ]
}
