/// The query part of a response: its pages (D-155).
internal struct WikipediaQuery: Decodable {
    /// The pages, in the API's order.
    internal let pages: [WikipediaPage]
}
