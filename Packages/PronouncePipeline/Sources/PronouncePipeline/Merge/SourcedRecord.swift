import PronounceKit

/// A record with the source it came from: what the merge takes in (`05` §4).
internal struct SourcedRecord: Sendable, Hashable {
    /// The source.
    internal let source: SourceCode

    /// The record.
    internal let record: Record

    /// Whether it holds native forms alone, which join the names there are and make no entry
    /// (D-475).
    internal var isNativeForm = false
}
