/// The query part of a response: its pages (D-155), and the titles that led to other ones
/// (REQ-REV-8).
internal struct WikipediaQuery: Decodable {
    /// The keys of a query's result.
    private enum CodingKeys: String, CodingKey {
        /// The titles written in another way.
        case normalized = "normalized"

        /// The pages.
        case pageList = "pages"

        /// The redirects.
        case redirects = "redirects"
    }

    /// The pages, in the API's order.
    internal let pages: [WikipediaPage]

    /// Where the titles asked for lead that the API writes in another way, or that are redirects
    /// it was asked to follow; empty when there are none.
    internal let moves: [WikipediaMove]

    /// Reads a query's result, taking an absent list of moves as empty.
    ///
    /// - Parameter decoder: The decoder.
    /// - Throws: `DecodingError` when it does not have the shape of a result.
    internal init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        pages = try container.decode([WikipediaPage].self, forKey: .pageList)
        moves =
            (try container.decodeIfPresent([WikipediaMove].self, forKey: .normalized) ?? [])
            + (try container.decodeIfPresent([WikipediaMove].self, forKey: .redirects) ?? [])
    }
}
