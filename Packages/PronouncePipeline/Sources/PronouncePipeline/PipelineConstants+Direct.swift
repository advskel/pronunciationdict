import PronounceKit

/// The parameters of the direct calls (REQ-GEN-12, P-GEN-13, D-501, D-502).
extension PipelineConstants {
    /// P-GEN-13: the model that answers `missing-names` (D-501).
    internal static let directNamesModel = "claude-sonnet-5-6"

    /// P-GEN-13: its effort.
    internal static let directNamesEffort = "low"

    /// P-GEN-13: the names in one call, the hidden ones not counted.
    internal static let directNamesPerCall = 500

    /// P-GEN-13: the model that answers `known-people` (D-501).
    internal static let directPeopleModel = "claude-opus-5-6"

    /// P-GEN-13: its effort.
    internal static let directPeopleEffort = "medium"

    /// P-GEN-13: the people in one call, the hidden ones not counted.
    internal static let directPeoplePerCall = 300

    /// P-GEN-13: the hidden names in each call.
    internal static let directHiddenPerCall = 10

    /// P-GEN-13: the hidden names of a call of names that must be close.
    internal static let directNamesFewestClose = 7

    /// P-GEN-13: the hidden names of a call of people that must be close, fewer since a whole
    /// name is close only when each of its words is.
    internal static let directPeopleFewestClose = 2

    /// P-GEN-13: how often a line is asked before it is left out and listed.
    internal static let directTries = 3

    /// P-GEN-13: the calls that run at once.
    internal static let directCallsAtOnce = 40

    /// P-GEN-13: the used share of the week's limit at which the run stops, unless told otherwise.
    internal static let directShare = 0.80

    /// P-GEN-13: the seconds to wait before a failed call is made a second time (D-519).
    internal static let directFirstPause = 30

    /// P-GEN-13: the seconds to wait before a failed call is made a third time (D-519).
    internal static let directSecondPause = 120

    /// P-GEN-13: the pauses in order, so a call is made at most three times (D-519).
    internal static let directPauses = [directFirstPause, directSecondPause]

    /// P-GEN-13: the seconds after which a call is ended and counts as failed, 15 minutes (D-519).
    internal static let directCallSeconds = 900

    /// The seconds that a call told to end has before it is ended by force.
    internal static let directEndSeconds = 10

    /// P-GEN-13: the chunks put aside in a row that stop the run (D-519).
    internal static let directMostAside = 5

    /// P-GEN-13: the finished chunks in a row without a used share that stop the run.
    internal static let directMostSilent = 3

    /// P-GEN-13: the most characters of an answer line.
    internal static let directAnswerCharacters = 400

    /// The most tokens a call may write, more than any chunk needs.
    internal static let directOutputTokens = "128000"

    /// P-GEN-11: the words of the 600 people's names that must be close.
    internal static let fewestClosePeopleWords = 830

    /// The test of full names.
    internal static let foreignPeoplePath = "data/eval/foreign-people.jsonl"

    /// Where the lists of direct calls wait, one file each (`05` §1).
    internal static let directListFolder = "data/work/direct"

    /// The rare names of a build under way, removed at its end (REQ-DB-11).
    internal static let rareNamesPath = "\(workFolder)/rare-names.sqlite"

    /// The instructions, the hidden names, and the accepted answers of the direct calls.
    internal static let directFolder = "data/direct"

    /// P-GEN-13: the most countries named beside a name.
    internal static let directCountries = 2

    /// P-GEN-13: the most countries named beside a person, whose citizenships a source lists in no
    /// order of weight (R8-21).
    internal static let directPeopleCountries = 4

    /// P-GEN-13: the most words of a full name that is asked.
    internal static let directPeopleMostWords = 9

    /// The countries of the West and of Latin America, whose names are asked last (D-494).
    internal static let westPath = "\(directFolder)/west.tsv"

    /// Wikidata's people with articles in ten or more Wikipedias (D-495).
    internal static let wikidataKnown = SourceCode(rawValue: "wikidata_known")

    /// D-495: the fewest Wikipedias with an article about a well-known person.
    internal static let knownArticles = 10

    /// P-SRCH-7: how much more popular ten times as many Wikipedias make a person (D-525).
    internal static let famePerDecade = 30.0

    /// P-SRCH-7: the most popular that a person is, under the 110 of a common word (D-525).
    internal static let mostFame = 109

    /// The people whom the app has under another spelling than Wikidata (D-523).
    internal static let samePeoplePath = "\(directFolder)/same-people.tsv"

    /// The columns of that table.
    internal static let samePeopleColumns = ["name", "app", "reason"]

    /// P-GEN-13: a second country is named when the first has at most this many times its people.
    internal static let directCountryShare = 3

    /// P-GEN-14: the letters that a missing name has.
    internal static let missingNameLetters = 3...25

    /// P-GEN-14: the popularity (P-SRCH-7) of a word so common that a name of one person, one slip
    /// from it, is taken for the slip.
    internal static let commonWordPopularity = 110

    /// P-GEN-14: the fewest letters of such a word.
    internal static let commonWordLetters = 5

    /// Wikidata's people and names, every one, as QLever answered (D-494).
    internal static let wikidataEveryone = SourceCode(rawValue: "wikidata_everyone")

    /// The dictionary of Japanese names (D-496).
    internal static let jmnedict = SourceCode(rawValue: "jmnedict")

    /// The server that answers questions about Wikidata.
    internal static let qlever = "https://qlever.dev/api/wikidata"

    /// The prefixes of a question to it.
    internal static let wikidataPrefixes =
        "PREFIX wd: <http://www.wikidata.org/entity/> "
        + "PREFIX wdt: <http://www.wikidata.org/prop/direct/> "
        + "PREFIX wikibase: <http://wikiba.se/ontology#> "
        + "PREFIX rdfs: <http://www.w3.org/2000/01/rdf-schema#> "

    /// The seconds between two questions, since the server is a university's and free.
    internal static let qleverPauseSeconds = 30

    /// How much of an answer's end is searched for an error.
    internal static let qleverErrorBytes = 2_000
}
