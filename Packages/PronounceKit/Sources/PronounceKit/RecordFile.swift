/// Reads and writes a whole file of records, one a line (`04` §2).
public enum RecordFile {
    /// The character that ends each line.
    private static let newline: Character = "\n"

    /// Reads every line of a file.
    ///
    /// The newline that ends the file starts no line, and a blank line within it is rejected
    /// (REQ-REC-3). Each line is read on its own, so one bad line does not hide the others.
    ///
    /// - Parameters:
    ///   - text: The file's text.
    ///   - isFromOverrideList: Whether the file is the override list (REQ-IPA-10).
    /// - Returns: Each line's number, from 1, with its record or why it was rejected.
    public static func read(_ text: String, isFromOverrideList: Bool = false) -> [RecordFileLine] {
        var lines = text.split(separator: newline, omittingEmptySubsequences: false)
        if text.last == newline || text.isEmpty {
            lines.removeLast()
        }
        return lines.enumerated().map { index, line in
            let result = Result { () throws(RecordError) -> Record in
                try RecordReader.read(String(line), isFromOverrideList: isFromOverrideList)
            }
            return RecordFileLine(number: index + 1, result: result)
        }
    }

    /// Writes records as a file: one line each, every line ending in a newline (REQ-REC-2).
    ///
    /// - Parameter records: The records, in order.
    /// - Returns: The file's text.
    public static func write(_ records: [Record]) -> String {
        records.map { RecordWriter.line(for: $0) + String(newline) }.joined()
    }
}
