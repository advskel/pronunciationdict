/// What one source, or one name list, gave a build, for the report (REQ-OUT-2, REQ-IMP-2).
internal struct SourceStats {
    /// The code of the source or the list.
    internal let code: String

    /// How many rows it holds.
    internal let rowsRead: Int

    /// How many records a source gave, or how many names a name list gave.
    internal let recordsWritten: Int

    /// The rows rejected or skipped.
    internal let rejects: [RejectedRow]

    /// How many null values the source holds, which its rules skip (`05` §3, R1-37); 0 for a
    /// source without nulls and for a list.
    internal let nullsSkipped: Int

    /// The infobox names of Wikipedia's articles, with their counts and kinds (D-167); empty for
    /// every other source.
    internal var infoboxes: [String: InfoboxTally] = [:]

    /// The figures of a source's import.
    ///
    /// - Parameters:
    ///   - result: What the import gave.
    ///   - code: The source's code.
    /// - Returns: The figures.
    internal static func figures(of result: ImportResult, code: String) -> Self {
        var stats = Self(
            code: code,
            rowsRead: result.rowsRead,
            recordsWritten: result.records.count + result.nativeNames.count,
            rejects: result.rejects,
            nullsSkipped: result.nullsSkipped
        )
        stats.infoboxes = result.infoboxes
        return stats
    }
}
