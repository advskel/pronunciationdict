/// How a run of `pronounce-gate` ended.
internal struct GateOutcome: Equatable {
    /// The exit status for a run that found nothing wrong.
    internal static let passed: Int32 = 0

    /// The exit status for a run that found a breach of a rule.
    internal static let failed: Int32 = 1

    /// The exit status for a run that could not do its work.
    internal static let unusable: Int32 = 2

    /// The lines to print.
    internal let lines: [String]

    /// The exit status.
    internal let status: Int32
}
