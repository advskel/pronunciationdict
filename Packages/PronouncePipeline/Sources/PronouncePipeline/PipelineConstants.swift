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
    /// sources (D-117).
    internal static let mergeLists = [censusLastNames, censusFirstNames, wordFrequency]

    /// D-117: the rank of the first list the merge uses in the `source` table, after P-SRC's
    /// last.
    internal static let firstListRank = 12

    /// P-DEV-5: the largest dictionary file, 150 MB.
    internal static let largestDictionary = 150_000_000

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

    /// The dictionary the build writes, from the repository's root (REQ-DB-9).
    internal static let dictionaryPath = "App/Resources/dictionary.sqlite"

    /// The build's report, from the repository's root (REQ-OUT-2).
    internal static let reportPath = "data/out/report.md"

    /// The full list of disagreements, from the repository's root (D-118).
    internal static let disagreementsPath = "data/out/disagreements.tsv"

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
    /// owner's GitHub no-reply address, which every commit carries already (D-154).
    internal static let userAgent =
        "pronounce-pipeline/1.0 (70663321+advskel@users.noreply.github.com)"

    /// D-24: Wikipedia's API, which the crawl asks one request at a time.
    internal static let wikipediaAPI = "https://en.wikipedia.org/w/api.php"

    /// REQ-SRC-4: the template whose articles are crawled.
    internal static let wikipediaTemplate = "Template:IPAc-en"

    /// The titles of one list request: the most a client without higher limits may ask for.
    internal static let wikipediaListBatch = 500

    /// REQ-SRC-4: the titles of one lead request.
    internal static let wikipediaLeadBatch = 50

    /// REQ-SRC-4: the most seconds of replication lag a request accepts (`maxlag`).
    internal static let wikipediaMaxLag = 5

    /// D-155: the fewest seconds to wait when the server reports lag or a rate limit.
    internal static let wikipediaPauseSeconds = 5

    /// D-155: how many times one request is tried while the server asks to wait.
    internal static let wikipediaAttempts = 30

    /// D-155: the crawl's work folder, in Wikipedia's folder under `data/raw/`.
    internal static let wikipediaWorkFolder = "work"

    /// D-155: the start of the snapshot's name, which its date and extension follow.
    internal static let wikipediaSnapshotPrefix = "wikipedia-"

    /// D-155: the snapshot's extension.
    internal static let wikipediaSnapshotExtension = ".jsonl.gz"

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

    /// `05` table 3.2 (D-167): the words of an infobox's name that give each kind, in the order
    /// the rows are tried; a musical artist that is a group is decided before them.
    internal static let infoboxKinds: [(kind: EntryKind, words: [String])] = [
        (.name, ["given name", "surname"]),
        (
            .person,
            [
                "person", "biography", "officeholder", "musical artist", "artist", "writer", "poet",
                "philosopher", "scientist", "academic", "royalty", "monarch", "noble",
                "sportsperson", "athlete", "player", "coach", "military person", "criminal",
                "saint", "clergy", "christian leader", "pope", "pharaoh", "economist", "actor",
                "comedian", "presenter", "model", "astronaut", "architect", "engineer",
                "theologian", "scholar", "composer", "creator", "designer", "journalist", "chef",
                "spy", "cricketer", "golfer", "boxer", "wrestler", "martial artist", "judoka",
                "swimmer", "cyclist", "skater", "curler", "racing driver", "politician",
                "pageant titleholder", "personality",
            ]
        ),
        (
            .organization,
            [
                "company", "organization", "organisation", "political party", "university",
                "college", "school", "club", "team", "military unit", "airline", "agency",
                "legislature", "parliament", "broadcasting", "newspaper", "record label",
                "hospital", "union",
            ]
        ),
        (
            .place,
            [
                "settlement", "place", "country", "county", "state", "province", "region",
                "district", "municipality", "commune", "comune", "dimos", "subdivision", "city",
                "town", "village", "neighborhood", "neighbourhood", "island", "islands", "river",
                "body of water", "lake", "mountain", "hill", "valley", "forest", "glacier",
                "peninsula", "peninsulas", "protected area", "park", "ecoregion", "street", "road",
                "bridge", "station", "building", "historic site", "castle", "church", "lighthouse",
                "venue", "stadium", "airport", "constituency", "electorate", "dependency", "nrhp",
                "world heritage site", "military installation",
            ]
        ),
    ]

    /// `05` table 3.2: an infobox named "name" alone gives `name` (D-167).
    internal static let nameInfobox = "name"

    /// D-167: the infobox that gives `organization` for a group and `person` otherwise.
    internal static let musicalArtistInfobox = "musical artist"

    /// D-167: the `background` value of a musical group.
    internal static let groupBackground = "group_or_band"

    /// D-167: the endings of a title that give `name`.
    internal static let nameTitleEndings = [" (surname)", " (given name)", " (name)"]

    /// D-167: the words of a peerage, which make a title "X, Y" a person's.
    internal static let peerageWords: Set<String> = [
        "lord", "lady", "baron", "baroness", "viscount", "viscountess", "earl", "countess",
        "marquess", "duke", "duchess",
    ]

    /// P-SRC: the override list (rank 1).
    internal static let override = SourceCode.override

    /// P-SRC: the AI answers made in bulk, whose pronunciations alone are labeled `ai`
    /// (REQ-MRG-4, REQ-MRG-9).
    internal static let generated = SourceCode(rawValue: "generated")

    /// P-SRC: Wikipedia.
    internal static let wikipedia = SourceCode(rawValue: "wikipedia")

    /// P-SRC: Say How, from the Library of Congress.
    internal static let sayHow = SourceCode(rawValue: "sayhow")

    /// P-SRC: the VOA Pronunciation Guide.
    internal static let voa = SourceCode(rawValue: "voa")

    /// P-SRC: Wiktionary.
    internal static let wiktionary = SourceCode(rawValue: "wiktionary")

    /// P-SRC: Moby Pronunciator II.
    internal static let moby = SourceCode(rawValue: "moby")

    /// The sources pinned by a snapshot that cannot be downloaded again: Wikipedia's crawl
    /// (D-155) and M1's archives of the two respelling sources, `sayhow` and `voa` (D-170).
    internal static let snapshotSources: Set<SourceCode> = [wikipedia, sayHow, voa]

    /// P-SRC: the sources in rank order; the first has rank 1.
    internal static let sourcesByRank: [SourceCode] = [
        override, wikipedia, sayHow, voa, misakiGold, misakiSilver, wiktionary, amepd, cmudict,
        moby, generated,
    ]

    /// P-SRC: the family of each source; a source not listed is a family of its own.
    internal static let families: [SourceCode: String] = [
        misakiGold: "misaki", misakiSilver: "misaki", amepd: "cmu", cmudict: "cmu",
    ]

    /// P-SRC: the sources that give no capital letters.
    internal static let sourcesWithoutCapitals: Set<SourceCode> = [misakiSilver, amepd, cmudict]

    /// P-CONF-3: Wikipedia's confidence alone.
    internal static let wikipediaConfidence = 0.85

    /// P-CONF-3: Misaki gold's confidence alone.
    internal static let misakiGoldConfidence = 0.80

    /// P-CONF-3: the confidence alone of Wiktionary, AmEPD, and CMUdict.
    internal static let dictionaryConfidence = 0.75

    /// P-CONF-3: the confidence alone of Say How (the Library of Congress).
    internal static let sayHowConfidence = 0.70

    /// P-CONF-3: the confidence alone of VOA and Misaki silver.
    internal static let respellingConfidence = 0.60

    /// P-CONF-3: Moby's confidence alone.
    internal static let mobyConfidence = 0.50

    /// P-CONF-3: the AI answers' confidence alone.
    internal static let generatedConfidence = 0.40

    /// P-CONF-3: each source's confidence when its family is alone; the override list's is
    /// P-CONF-1.
    internal static let confidences: [SourceCode: Double] = [
        override: overrideConfidence, wikipedia: wikipediaConfidence, sayHow: sayHowConfidence,
        voa: respellingConfidence, misakiGold: misakiGoldConfidence,
        misakiSilver: respellingConfidence, wiktionary: dictionaryConfidence,
        amepd: dictionaryConfidence, cmudict: dictionaryConfidence, moby: mobyConfidence,
        generated: generatedConfidence,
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
    internal static let topPopularity = 255.0

    /// P-SRCH-7: how much popularity each power of ten in a rank takes away.
    internal static let popularityPerDecade = 42.0

    /// P-SRCH-7: the lowest popularity, which is also the figure with no data.
    internal static let lowestPopularity = 1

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
}
