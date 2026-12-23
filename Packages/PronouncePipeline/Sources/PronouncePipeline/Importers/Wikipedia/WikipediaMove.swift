/// A title asked for and the one the API gives instead: the same written in another way, or where
/// a redirect leads (REQ-REV-8).
internal struct WikipediaMove: Decodable {
    /// The keys of a move.
    private enum CodingKeys: String, CodingKey {
        /// The title asked for.
        case from = "from"

        /// The title it leads to.
        case target = "to"
    }

    /// The title asked for.
    internal let from: String

    /// The title it leads to.
    internal let target: String
}
