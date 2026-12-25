import PronounceKit

/// Bulk generation's parameters, files, and the list of US places (`08` §2, D-312 to D-326).
///
/// P-GEN-6 (lines a part) and P-GEN-8 (rejections before a stop) rule the generator subagent
/// and `/generate`, not this tool: they are in `.claude/agents/pronunciation-generator.md` and
/// `.claude/skills/generate/SKILL.md`.
extension PipelineConstants {
    /// P-GEN-1: the model that answers the chunks, as the log records it (REQ-GEN-5).
    internal static let generatorModel = "Claude Opus 5.6"

    /// P-GEN-1: the models that answered chunks before the current one (D-436), whose log lines
    /// stay as they are.
    internal static let earlierGeneratorModels: Set<String> = ["Claude Opus 5.5"]

    /// P-GEN-1: the model's effort, as the log records it (REQ-GEN-5).
    internal static let generatorEffort = "medium"

    /// P-GEN-2: the lines of a list in each chunk.
    internal static let chunkLines = 200

    /// P-GEN-3: the hidden canaries in each chunk.
    internal static let canariesPerChunk = 5

    /// P-GEN-10: how many of a chunk's canaries are of the kinds its list wants first, such as
    /// `fiction` and `myth` in the fictional names (REQ-GEN-2, D-423).
    internal static let fewestFirstCanaries = 3

    /// P-GEN-4: the fewest close canaries an accepted chunk has.
    internal static let fewestCloseCanaries = 4

    /// P-GEN-4: the largest share of the lines asked that may fail (D-318); a chunk with more is
    /// rejected.
    internal static let largestFailedShare = 0.10

    /// P-GEN-11: the close American forms with which the run of `world-names` starts by itself.
    internal static let fewestCloseForeignNames = 201

    /// The names of the test before that run (REQ-GEN-11, D-477).
    internal static let foreignNamesPath = "data/eval/foreign-names.jsonl"

    /// P-GEN-7: the most frequent words considered for generation (D-317).
    internal static let frequentWordsConsidered = 100_000

    /// REQ-GEN-2, D-319: the fewest source families that give a canary's pronunciation.
    internal static let canaryFamilies = 2

    /// The source code of the list of US places (D-315).
    internal static let usPlaces = SourceCode(rawValue: "us_places")

    /// The folder of accepted chunks, the log, and the instructions (REQ-GEN-5).
    internal static let generatedFolder = "data/generated"

    /// The log of accepted chunks, in `generatedFolder` (REQ-GEN-5).
    internal static let generatedLog = "log.jsonl"

    /// The generator's instructions, in `generatedFolder` (REQ-GEN-3).
    internal static let generatorInstructions = "INSTRUCTIONS.md"

    /// REQ-GEN-2, D-477: the names that may be canaries of `world-names`, one a line.
    internal static let worldCanariesPath = "\(generatedFolder)/world-canaries.tsv"

    /// The folder of chunk files waiting for answers, not in git (D-323).
    internal static let gapsFolder = "data/work/gaps"

    /// The extension of a chunk's lines, as the generator is given them.
    internal static let chunkLinesExtension = "txt"

    /// What follows a chunk's name in the file of its canaries.
    internal static let canariesSuffix = ".canaries.jsonl"

    /// What follows a chunk's name, before the part's number, in an answer part (D-314).
    internal static let partInfix = ".part-"

    /// What separates a line's spelling from its context, as the instructions write it.
    internal static let lineSeparator = " | "

    /// D-315: the summary levels of the Census file kept: incorporated places and minor civil
    /// divisions.
    internal static let placeSummaryLevels: Set<String> = ["162", "061"]

    /// D-315: the functional status of an active government.
    internal static let activeStatus = "A"

    /// D-323: the type words a Census place name ends with, which are dropped.
    internal static let placeTypeWords: Set<String> = [
        "city", "town", "village", "borough", "township", "plantation", "municipality",
        "corporation",
    ]

    /// D-323: the extra word of a town's legal name ("Weymouth Town city").
    internal static let extraTownWord = "Town"

    /// D-323: the state whose towns' legal names carry the extra word.
    ///
    /// All 13 such names in the Census file are Massachusetts towns; elsewhere "Town" is part of
    /// the name, as in Old Town, Maine (R4-43).
    internal static let extraTownWordState = "Massachusetts"

    /// D-325: the word before "township" in a Michigan charter township, dropped with it.
    internal static let charterWord = "charter"

    /// D-326: the words before "borough" in an Alaska city and borough, dropped with it.
    internal static let cityAndWords = ["city", "and"]

    /// D-325: the brackets around a place's common name, which is listed instead.
    internal static let commonNameBrackets: (open: Character, close: Character) = ("(", ")")

    /// D-323: a consolidated government's remainder, which is skipped.
    internal static let balanceMark = "(balance)"

    /// D-323: the endings of a consolidated government's name, which is skipped.
    internal static let consolidatedEndings = [" County", " urban county"]

    /// D-323: the word in a consolidated government's name, which is skipped.
    internal static let governmentWord = "government"

    /// D-323: the characters that make a Census place name skipped.
    internal static let skippedPlaceCharacters: Set<Character> = [",", "/"]
}
