import PronounceKit

/// What one row of the drop list removed, for the report (REQ-MRG-10, REQ-OUT-2, D-188).
internal struct DroppedPronunciation: Sendable, Hashable {
    /// The row.
    internal let row: DropRow

    /// Every source that gave the pronunciation in the entry, in rank order, each once.
    internal let sources: [SourceCode]

    /// Every text removed, each once, in code-point order: the row's, and each other form of
    /// the same sound (REQ-MRG-2, D-208).
    internal let texts: [String]

    /// Whether the entry was left with no pronunciation, so that it is not made.
    internal let leftNothing: Bool
}
