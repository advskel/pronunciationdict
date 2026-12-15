import PronounceKit

/// What makes records one entry: the same merge key, kind, and context (REQ-MRG-1, D-114).
///
/// The merge key and the context are compared as exact text, scalar by scalar (R1-47).
internal struct EntryID: Sendable, Hashable {
    /// The merge key of the spelling (REQ-KEY-4).
    internal let mergeKey: String

    /// The kind.
    internal let kind: EntryKind

    /// The context, as exact text.
    internal let context: String

    /// Whether two values name the same entry.
    ///
    /// - Parameters:
    ///   - lhs: One value.
    ///   - rhs: Another.
    /// - Returns: True for the same kind and the same exact merge key and context.
    internal static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.kind == rhs.kind && ExactText(lhs.mergeKey) == ExactText(rhs.mergeKey)
            && ExactText(lhs.context) == ExactText(rhs.context)
    }

    /// Hashes the kind and the exact texts, so that equal values hash alike.
    ///
    /// - Parameter hasher: The hasher.
    internal func hash(into hasher: inout Hasher) {
        hasher.combine(ExactText(mergeKey))
        hasher.combine(kind)
        hasher.combine(ExactText(context))
    }
}
