/// What the second reviewer said of a proposed change (REQ-REV-10).
internal enum LookVerdict: Sendable, Hashable {
    /// The second reviewer picked the proposed version too, so the change is made.
    case agreed

    /// Nobody was asked yet, so the change is not made and is to be asked about.
    case notAsked

    /// The second reviewer picked today's version, or neither, so nothing changes.
    case refused
}
