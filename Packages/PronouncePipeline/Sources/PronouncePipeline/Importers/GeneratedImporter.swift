import Foundation

/// Imports the source `generated`: the accepted chunks of AI answers in `data/generated/`,
/// only the files named `<list>-<number>.jsonl`, never the log or the instructions (`05` §3,
/// REQ-GEN-7, D-323).
///
/// Each pronunciation was saved with `reviewed` false (D-323); the merge labels and flags them
/// (REQ-MRG-4, REQ-MRG-9, D-320).
internal enum GeneratedImporter {
    /// Reads every accepted chunk.
    ///
    /// - Parameter root: The repository's folder.
    /// - Returns: The records, chunk by chunk.
    /// - Throws: `PipelineError` for a file that cannot be read or a line that breaks a rule of
    ///   the record format (REQ-IMP-2).
    internal static func importChunks(root: URL) throws(PipelineError) -> ImportResult {
        let records = try AcceptedChunks.read(root: root).records
        return ImportResult(
            rowsRead: records.count,
            records: records,
            rejects: [],
            nullsSkipped: 0,
            flapsWithoutT: []
        )
    }
}
