/// What became of a reference's row (REQ-EVAL-7).
internal enum RowOutcome: Sendable {
    /// It was measured.
    case compared(ComparedRow)

    /// The dictionary has no entry of the spelling: a headword we may lack.
    case missing

    /// It is about a person or a place that no entry of ours is about.
    case noSuchPerson

    /// Its sounds are given only in part, or in shorthand.
    case unread
}
