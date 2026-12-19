/// Whether a lookup gave a result, for the recent searches (REQ-USR-1, D-253).
extension SearchContent {
    /// Whether the content is a result: cards, a built entry, or a correction, not
    /// "No pronunciation found".
    internal var givesResult: Bool {
        switch self {
        case .cards(let cards, _), .corrected(_, let cards):
            !cards.isEmpty

        case .guessing, .hint, .nothingFound, .opening, .problem, .suggestions:
            false
        }
    }
}

/// Whether a submit's answer is on screen, for VoiceOver (REQ-A11Y-1, D-331).
extension SearchContent {
    /// Whether the content answers a submit: cards, a correction, or "No pronunciation found";
    /// not the progress mark alone, which comes before the answer.
    internal var answersSubmit: Bool {
        switch self {
        case .cards(let cards, _):
            !cards.isEmpty

        case .corrected, .nothingFound:
            true

        case .guessing, .hint, .opening, .problem, .suggestions:
            false
        }
    }
}
