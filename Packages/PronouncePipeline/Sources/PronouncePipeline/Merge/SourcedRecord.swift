import PronounceKit

/// A record with the source it came from: what the merge takes in (`05` §4).
internal struct SourcedRecord: Sendable, Hashable {
    /// The source.
    internal let source: SourceCode

    /// The record.
    internal let record: Record
}
