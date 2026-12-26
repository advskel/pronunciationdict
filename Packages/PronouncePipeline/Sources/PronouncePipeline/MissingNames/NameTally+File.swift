import Foundation

/// A tally from the file of a table (REQ-SRC-5).
extension NameTally {
    /// Reads a table.
    ///
    /// - Parameters:
    ///   - url: The packed file.
    ///   - path: Its path, for the error.
    /// - Throws: `PipelineError.unreadableFile` for a broken file or row.
    internal init(url: URL, path: String) throws(PipelineError) {
        var tally = Self()
        let add = { (line: Data) throws(PipelineError) in
            let row = String(bytes: line, encoding: .utf8) ?? ""
            try tally.add(row: Substring(row), file: path)
        }
        try GzipLineStream(url: url, path: path).forEachLine(add)
        self = tally
    }
}
