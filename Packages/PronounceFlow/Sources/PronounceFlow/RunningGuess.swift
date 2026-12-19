import PronounceFallback

/// Step 7 under way for one query: what a second submit of the query joins, so that no engine is
/// asked twice (REQ-SAVE-1, D-270, D-284).
internal struct RunningGuess {
    /// The query as last submitted.
    internal var text: String

    /// The number of the lookup whose result the answers show in; a submit that joins moves it
    /// on.
    internal var lookup: Int

    /// The submission the query is kept under (REQ-USR-1, D-276).
    internal var submission: Submission

    /// Step 4's "Did you mean" words, shown above the answers (REQ-FLOW-3).
    internal var didYouMean: [String]

    /// The answers so far, in P-FB-3's order.
    internal var answers: [EngineAnswer] = []

    /// Whether the query was kept among the recent searches for its submission.
    internal var isRemembered = false

    /// The asks themselves, which a submit waits for.
    internal var task: Task<Void, Never>?
}
