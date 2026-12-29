/// One line that `claude` prints: a limit's state, the call's result, or something else
/// (REQ-GEN-12).
internal struct DirectEvent: Decodable, Sendable {
    /// The fields' names.
    private enum CodingKeys: String, CodingKey {
        /// Whether the call failed.
        case failed = "is_error"

        /// The event's name.
        case kind = "type"

        /// The state of the limits.
        case limit = "rate_limit_info"

        /// The model's text.
        case text = "result"
    }

    /// The name of the event that ends a call.
    private static let resultKind = "result"

    /// The state of the limits, if the event tells it.
    internal let limit: DirectLimit?

    /// The model's whole text, if the event ends a call that did not fail.
    internal let text: String?

    /// What went wrong, if the event ends a call that failed and says it.
    internal let failure: String?

    /// Reads an event.
    ///
    /// - Parameter decoder: The decoder.
    /// - Throws: A decoding error when a field has another type.
    internal init(from decoder: any Decoder) throws {
        let fields = try decoder.container(keyedBy: CodingKeys.self)
        limit = try fields.decodeIfPresent(DirectLimit.self, forKey: .limit)
        let isResult = try fields.decode(String.self, forKey: .kind) == Self.resultKind
        let failed = try isResult && fields.decode(Bool.self, forKey: .failed)
        let result = isResult ? try fields.decodeIfPresent(String.self, forKey: .text) : nil
        text = failed ? nil : result
        failure = failed ? result : nil
    }
}
