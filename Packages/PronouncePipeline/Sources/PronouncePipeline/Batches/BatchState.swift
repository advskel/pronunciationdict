/// What the server says of a batch (REQ-GEN-16).
internal struct BatchState: Decodable, Equatable, Sendable {
    /// A page of batches, the newest first.
    internal struct Page: Decodable, Sendable {
        /// The batches.
        internal let data: [BatchState]
    }

    /// How many of its calls are where; their sum is always the batch's size.
    internal struct Counts: Decodable, Equatable, Sendable {
        /// Those called off.
        internal let canceled: Int

        /// Those that failed.
        internal let errored: Int

        /// Those that the server did not come to within a day.
        internal let expired: Int

        /// Those under way.
        internal let processing: Int

        /// Those answered.
        internal let succeeded: Int

        /// The batch's size.
        internal var all: Int { canceled + errored + expired + processing + succeeded }
    }

    /// The fields' names, as the decoder gives them.
    private enum CodingKeys: String, CodingKey {
        /// The batch's ID.
        case batchID = "id"

        /// When it was made.
        case createdAt = "createdAt"

        /// Where it is.
        case processingStatus = "processingStatus"

        /// Its calls.
        case requestCounts = "requestCounts"
    }

    /// The status of a batch whose results are ready.
    private static let endedStatus = "ended"

    /// The batch's ID.
    internal let batchID: String

    /// Where it is.
    internal let processingStatus: String

    /// Its calls.
    internal let requestCounts: Counts

    /// When it was made, as the server writes it.
    internal let createdAt: String

    /// Whether its results are ready.
    internal var isEnded: Bool { processingStatus == Self.endedStatus }
}
