import Foundation

/// An importer: it turns one source's file into records (`05` §3).
///
/// It reads only the file it is given, which is in its own folder under `data/raw/` (REQ-IMP-3).
internal protocol SourceImporter {
    /// Reads the source.
    ///
    /// - Parameters:
    ///   - data: The source file's bytes.
    ///   - file: The file's name, for errors.
    /// - Returns: The records, the rejected rows, and the count of rows read.
    /// - Throws: `PipelineError.unreadableFile` when the file as a whole cannot be read.
    func importRows(from data: Data, file: String) throws(PipelineError) -> ImportResult
}
