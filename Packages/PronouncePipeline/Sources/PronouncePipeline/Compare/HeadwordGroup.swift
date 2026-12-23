/// The parts of the list of missing headwords (REQ-GEN-1, D-446).
internal enum HeadwordGroup: String, Sendable {
    /// Both private references have them.
    case both = "both"

    /// Only the first reference has them.
    case firstOnly = "first"

    /// The word frequency list has them.
    case frequency = "frequency"

    /// Only the second reference has them.
    case secondOnly = "second"

    /// The parts in the order REQ-GEN-1 asks them.
    internal static let ordered: [Self] = [.frequency, .both, .firstOnly, .secondOnly]
}
