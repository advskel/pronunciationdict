/// What one source gave a build, for the report (REQ-OUT-2).
internal struct SourceStats {
    /// The source's code.
    internal let code: String

    /// How many rows the source holds.
    internal let rowsRead: Int

    /// How many records it gave.
    internal let recordsWritten: Int

    /// The rows rejected or skipped.
    internal let rejects: [RejectedRow]
}
