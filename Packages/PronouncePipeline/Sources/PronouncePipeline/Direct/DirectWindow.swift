/// One limit of the plan (REQ-GEN-12).
internal struct DirectWindow: Decodable, Sendable {
    /// The used share, from 0 to 1.
    internal let utilization: Double?
}
