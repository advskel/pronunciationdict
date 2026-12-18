/// What the search screen's one content area shows (REQ-UI-2, `06` §4).
public enum SearchContent: Sendable, Hashable {
    /// A result: its cards (REQ-UI-9), below step 4's "Did you mean" words when a later step
    /// gave it (REQ-FLOW-3).
    case cards([EntryCard], didYouMean: [String])

    /// A corrected result: the correction line, then its cards (REQ-UI-15, REQ-FLOW-6).
    case corrected(SearchCorrection, [EntryCard])

    /// Step 7 under way with no guess yet: the progress mark alone, below any "Did you mean"
    /// words, until Apple's on-phone model answers (`06` §4, D-269).
    case guessing(didYouMean: [String])

    /// The field is empty: the recent searches, or the one-line hint when there are none
    /// (REQ-UI-7, D-130).
    case hint

    /// Nothing matched: "No pronunciation found", with any "Did you mean" words (REQ-UI-23).
    case nothingFound(didYouMean: [String])

    /// The dictionary is being opened.
    case opening

    /// The dictionary cannot be used; search is disabled (REQ-DB-3, REQ-UI-16).
    case problem(DictionaryProblem)

    /// While typing: the suggestions for the text so far, none when nothing matches
    /// (REQ-UI-6, REQ-SRCH-2).
    case suggestions([String])
}
