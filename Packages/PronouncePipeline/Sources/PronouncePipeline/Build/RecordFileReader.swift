import PronounceKit

/// Reads a file of records that must be valid whole (REQ-IMP-2).
///
/// That is the override list (`05` §3) and the fixture's records (D-119). An invalid line fails
/// the command instead of being logged. Lines end in LF or in CRLF: `PronounceKit`'s
/// `RecordFile` splits them, so a file saved with CRLF reads line by line too (R1-21).
internal enum RecordFileReader {
    /// Reads every record of a file.
    ///
    /// - Parameters:
    ///   - text: The file's text.
    ///   - file: The file's path, for errors.
    ///   - isFromOverrideList: Whether the file is the override list (REQ-IPA-10).
    /// - Returns: The records, in order.
    /// - Throws: `PipelineError.invalidRecord` for the first line that breaks a rule of `04`.
    internal static func records(from text: String, file: String, isFromOverrideList: Bool)
        throws(PipelineError) -> [Record]
    {
        var records: [Record] = []
        for line in RecordFile.read(text, isFromOverrideList: isFromOverrideList) {
            switch line.result {
            case .success(let record):
                records.append(record)

            case .failure(let error):
                throw .invalidRecord(file: file, line: line.number, reason: "\(error)")
            }
        }
        return records
    }
}
