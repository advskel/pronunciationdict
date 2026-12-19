/// An item's spelling, kind, and context, which name it in the answers file.
internal struct EvaluationKey: Sendable, Hashable, Comparable {
    /// The spelling.
    internal let spelling: String

    /// The kind's code (P-ENT-1).
    internal let kind: String

    /// The context, empty for a word or a name.
    internal let context: String

    /// Orders keys by code points, spelling first.
    ///
    /// - Parameters:
    ///   - lhs: One key.
    ///   - rhs: Another.
    /// - Returns: True when `lhs` comes first.
    internal static func < (lhs: Self, rhs: Self) -> Bool {
        if lhs.spelling != rhs.spelling {
            return lhs.spelling.precedesInCodePoints(rhs.spelling)
        }
        if lhs.kind != rhs.kind {
            return lhs.kind.precedesInCodePoints(rhs.kind)
        }
        return lhs.context.precedesInCodePoints(rhs.context)
    }
}
