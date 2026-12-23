/// What `check-review` finds of one answer (REQ-REV-3, REQ-REV-11).
internal enum ReviewVerdict<Kept: Encodable & Sendable>: Sendable {
    /// An answer that breaks a rule of its list, so that its line failed.
    case failed

    /// A valid answer to an asked line, and what is saved of it; nil when it only says that the
    /// line was looked at (REQ-REV-14).
    case kept(Kept?)

    /// A valid answer to a hidden line that is right.
    case right

    /// A valid answer to a hidden line that is wrong.
    case wrong
}
