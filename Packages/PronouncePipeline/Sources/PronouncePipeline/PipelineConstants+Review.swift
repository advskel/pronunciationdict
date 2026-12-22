/// The values of the AI review (`05` §4.2, D-432).
extension PipelineConstants {
    /// P-REV-1: the model that answers the review, as the log records it (REQ-REV-3).
    internal static let reviewModel = "Claude Opus 5.6"

    /// P-REV-1: the model's effort, as the log records it.
    internal static let reviewEffort = "medium"

    /// P-REV-2: the lines of a review chunk, without its hidden lines.
    internal static let reviewChunkLines = 200

    /// P-REV-3: the hidden lines of a review chunk that are split words, and as many whole ones.
    internal static let reviewHiddenOfEach = 5

    /// P-REV-4: the fewest hidden lines that must be right in an accepted review chunk.
    internal static let reviewFewestRight = 8

    /// P-REV-4: the largest share of a review chunk's lines that may fail.
    internal static let reviewLargestFailure = 0.10

    /// P-REV-5: the popularity from which a word with several meanings in Wiktionary is asked about
    /// (REQ-REV-1).
    internal static let reviewedPopularity = 75

    /// REQ-REV-3: the folder of the accepted answers, in git.
    internal static let reviewFolder = "data/review"

    /// The folder of the fixture's own accepted answers, in the fixture's folder (D-119).
    internal static let fixtureReview = "review"

    /// REQ-REV-2: the folder of review chunks waiting for answers, not in git.
    internal static let reviewWorkFolder = "data/work/review"

    /// REQ-REV-1: the words no accepted answer covers, which `build` writes.
    internal static let sensesPath = "data/out/senses.jsonl"

    /// REQ-REV-2: the lines whose answer is certain, which `build` writes, to hide in chunks.
    internal static let senseControlsPath = "data/out/sense-controls.jsonl"
}
