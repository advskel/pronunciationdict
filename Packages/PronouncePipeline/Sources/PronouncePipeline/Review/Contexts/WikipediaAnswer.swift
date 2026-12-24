/// One answer of Wikipedia's API about some titles, and whether the next one goes on with it
/// (REQ-REV-8).
internal struct WikipediaAnswer: Decodable {
    /// The keys of an answer.
    private enum CodingKeys: String, CodingKey {
        /// The query's result.
        case query = "query"

        /// What to ask for the rest of the batch, there only when there is more.
        case rest = "continue"
    }

    /// The query's result.
    internal let query: WikipediaQuery

    /// Whether the batch goes on in the next answer.
    internal let isContinued: Bool

    /// Reads an answer.
    ///
    /// - Parameter decoder: The decoder.
    /// - Throws: `DecodingError` for one without a result, such as an error of the API.
    internal init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        query = try container.decode(WikipediaQuery.self, forKey: .query)
        isContinued = container.contains(.rest)
    }
}
