/// REQ-SAVE-2's background ask under way for one saved answer: what a second submit of the query
/// joins, so that no engine is asked twice (D-284).
internal struct RunningRefresh {
    /// The number of the lookup whose result the new answer shows in; a submit that joins moves
    /// it on.
    internal var lookup: Int

    /// Step 4's "Did you mean" words, shown above the answers (REQ-FLOW-3).
    internal var didYouMean: [String]

    /// Whether an engine is being asked, so the progress mark shows (D-269).
    internal var isAsking = false
}
