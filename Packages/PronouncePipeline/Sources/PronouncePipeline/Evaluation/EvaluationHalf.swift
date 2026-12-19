/// Why an item is in the evaluation set (D-288).
internal enum EvaluationHalf: Sendable, Hashable, CaseIterable {
    /// Drawn from a stated list without regard to difficulty.
    case list

    /// Chosen because its spelling could mislead a reader.
    case misleading

    /// The code written in the set's `chosen.half` field and in the per-item table.
    internal var code: String {
        switch self {
        case .list:
            "list"

        case .misleading:
            "misleading"
        }
    }

    /// Finds the half a code names.
    ///
    /// - Parameter code: `list` or `misleading`.
    internal init?(code: String) {
        guard let half = Self.allCases.first(where: { $0.code == code }) else {
            return nil
        }
        self = half
    }
}
