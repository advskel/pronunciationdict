/// What matches an answer to a line asked: the search key of the spelling and the exact context
/// (D-318).
internal struct GapMatch: Hashable, Sendable {
    /// The spelling's search key (REQ-KEY-1).
    internal let key: String

    /// The context, as exact text; empty for a word or a name.
    internal let context: String
}
