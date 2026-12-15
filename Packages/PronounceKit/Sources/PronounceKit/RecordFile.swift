/// Reads and writes a whole file of records, one a line (`04` §2).
public enum RecordFile {
    /// The character that ends each line.
    private static let newline: Character = "\n"

    /// The line feed that ends each line, as a scalar: Swift counts a carriage return and a line
    /// feed together as one character, so lines are split by scalar (R1-21).
    private static let lineFeed: Unicode.Scalar = "\n"

    /// The carriage return that may come before a line feed.
    private static let carriageReturn: Unicode.Scalar = "\r"

    /// Reads every line of a file.
    ///
    /// Lines end in a line feed, or in a carriage return and a line feed (R1-21). The newline
    /// that ends the file starts no line, and a blank line within it is rejected (REQ-REC-3).
    /// Each line is read on its own, so one bad line does not hide the others.
    ///
    /// - Parameters:
    ///   - text: The file's text.
    ///   - isFromOverrideList: Whether the file is the override list (REQ-IPA-10).
    /// - Returns: Each line's number, from 1, with its record or why it was rejected.
    public static func read(_ text: String, isFromOverrideList: Bool = false) -> [RecordFileLine] {
        var lines = text.unicodeScalars.split(separator: lineFeed, omittingEmptySubsequences: false)
        if text.unicodeScalars.last == lineFeed || text.isEmpty {
            lines.removeLast()
        }
        return lines.enumerated().map { index, scalars in
            var line = String.UnicodeScalarView(scalars)
            if line.last == carriageReturn {
                line.removeLast()
            }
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
