/// What the search screen's one content area shows (REQ-UI-2, `06` §4).
public enum SearchContent: Sendable, Hashable {
    /// A result: its cards (REQ-UI-9).
    case cards([EntryCard])

    /// The field is empty: the one-line hint (D-130). Recent searches join it in M15.
    case hint

    /// Nothing matched: "No pronunciation found".
    case nothingFound

    /// The dictionary is being opened.
    case opening

    /// The dictionary cannot be used; search is disabled (REQ-DB-3, REQ-UI-16).
    case problem(DictionaryProblem)
}
