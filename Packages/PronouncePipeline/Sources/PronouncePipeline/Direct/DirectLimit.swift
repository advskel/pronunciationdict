/// What a call says of the plan's limits (REQ-GEN-12, D-502).
internal struct DirectLimit: Decodable, Sendable {
    /// The fields' names.
    private enum CodingKeys: String, CodingKey {
        /// Which limit the event is about.
        case kind = "rateLimitType"

        /// Whether calls are still allowed.
        case status = "status"

        /// That limit's used share.
        case utilization = "utilization"

        /// Every limit, by name.
        case windows = "unifiedWindows"
    }

    /// The name of the week's limit.
    private static let week = "seven_day"

    /// The status of a call that is refused.
    private static let refused = "rejected"

    /// The used share of the week's limit, from 0 to 1, if the call says it.
    internal let usedShare: Double?

    /// Whether the call is refused since a limit is reached.
    internal let isReached: Bool

    /// Reads the event's body: the week's window, or the limit the event is about.
    ///
    /// - Parameter decoder: The decoder.
    /// - Throws: A decoding error when a field has another type.
    internal init(from decoder: any Decoder) throws {
        let fields = try decoder.container(keyedBy: CodingKeys.self)
        let windows =
            try fields.decodeIfPresent([String: DirectWindow].self, forKey: .windows) ?? [:]
        let own =
            try fields.decodeIfPresent(String.self, forKey: .kind) == Self.week
            ? fields.decodeIfPresent(Double.self, forKey: .utilization) : nil
        usedShare = windows[Self.week]?.utilization ?? own
        isReached = try fields.decode(String.self, forKey: .status) == Self.refused
    }
}
