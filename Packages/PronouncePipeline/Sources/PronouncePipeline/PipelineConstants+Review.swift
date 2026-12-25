/// The values of the AI review (`05` §4.2, D-432).
extension PipelineConstants {
    /// P-REV-1: the model that answers the review, as the log records it (REQ-REV-3).
    internal static let reviewModel = "Claude Opus 5.6"

    /// P-REV-1: the model's effort for `senses`, `search`, and `sounds`, as the log records it.
    internal static let reviewEffort = "medium"

    /// P-REV-1: the model's effort for the lists of `reviewLowEffortLists`.
    internal static let reviewLowEffort = "low"

    /// P-REV-1: the lists answered at low effort, which the pilot found as good (D-450).
    internal static let reviewLowEffortLists: Set<ReviewList> = [.contexts, .looks, .order, .say]

    /// P-REV-1: the lists of low effort whose chunks may be answered again at the other one
    /// (D-483).
    internal static let reviewEitherEffortLists: Set<ReviewList> = [.say]

    /// P-REV-2: the lines of a review chunk, without its hidden lines.
    internal static let reviewChunkLines = 200

    /// P-REV-3, P-REV-10: the hidden lines of a review chunk.
    internal static let reviewHiddenLines = 10

    /// P-REV-10: the lines of a chunk of the list `say`, without its hidden lines.
    internal static let reviewSayLines = 400

    /// P-REV-10: the hidden lines of a chunk of the list `say`.
    internal static let reviewSayHiddenLines = 20

    /// P-REV-10: the lines of a chunk of the list `search`, which has no hidden ones.
    internal static let reviewSearchLines = 40

    /// P-REV-4, P-REV-11: the smallest share of the hidden lines that must be right in an accepted
    /// review chunk.
    internal static let reviewFewestRight = 0.80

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

    /// REQ-REV-5: how the files start that `build` writes for the review's later lists; the list's
    /// name follows.
    internal static let reviewQuestionsPrefix = "data/out/review-"

    /// REQ-REV-14: the extension of the file that names the lines an accepted chunk covered.
    internal static let reviewFingerprintsExtension = "seen"

    /// The effort that P-REV-1 gives a list.
    ///
    /// - Parameter list: The list.
    /// - Returns: The effort, as the log records it.
    internal static func reviewEffort(for list: ReviewList) -> String {
        reviewLowEffortLists.contains(list) ? reviewLowEffort : reviewEffort
    }

    /// The efforts at which a chunk of a list may be answered: its own, and for the lists of
    /// `reviewEitherEffortLists` the other one too (P-REV-1, D-483).
    ///
    /// - Parameter list: The list.
    /// - Returns: The efforts, as the log records them.
    internal static func reviewEfforts(for list: ReviewList) -> Set<String> {
        reviewEitherEffortLists.contains(list)
            ? [reviewLowEffort, reviewEffort] : [reviewEffort(for: list)]
    }
}
