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

    /// The User-Agent of every request (REQ-SRC-4).
    ///
    /// It names the tool and gives no name or email, as D-67's did.
    internal static let userAgent = "pronounce-pipeline (pronunciation-dict data pipeline)"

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
