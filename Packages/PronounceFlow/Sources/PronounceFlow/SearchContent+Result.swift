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
