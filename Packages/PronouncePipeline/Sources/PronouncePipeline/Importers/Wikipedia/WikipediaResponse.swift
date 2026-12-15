/// One response of the lead requests, as the snapshot keeps it (D-155).
internal struct WikipediaResponse: Decodable {
    /// The query's result, absent in an error answer.
    internal let query: WikipediaQuery?
}
