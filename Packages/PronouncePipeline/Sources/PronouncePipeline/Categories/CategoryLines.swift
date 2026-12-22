import Foundation

/// Reads and writes the JSON lines and the series table of the category step (REQ-CAT-2,
/// REQ-CAT-3, REQ-CAT-6).
internal enum CategoryLines {
    /// The columns of the series table: a name as an answer writes it, and the one name used.
    private static let seriesHeader = ["written", "series"]

    /// Reads a file of JSON lines.
    ///
    /// - Parameters:
    ///   - url: The file.
    ///   - path: Its path from the repository's folder, for errors.
    /// - Returns: The values, in order.
    /// - Throws: `PipelineError.missingInput` or `PipelineError.unreadableFile`, naming the line.
    internal static func read<Value: Decodable>(_ url: URL, path: String) throws(PipelineError)
        -> [Value]
    {
        var values: [Value] = []
        for (index, line) in try text(of: url, path: path).split(whereSeparator: \.isNewline)
            .enumerated()
        {
            guard let value = try? JSONDecoder().decode(Value.self, from: Data(line.utf8)) else {
                throw .unreadableFile(file: path, reason: "line \(index + 1) is not an answer")
            }
            values.append(value)
        }
        return values
    }

    /// Writes values as JSON lines, their keys in one order.
    ///
    /// - Parameter values: The values.
    /// - Returns: The text.
    internal static func text(of values: [some Encodable]) -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        // Plain structs of strings and numbers always encode, and JSONEncoder writes UTF-8.
        return values.map { value in
            (try? encoder.encode(value)).flatMap { String(bytes: $0, encoding: .utf8) } ?? ""
        }
        .map { $0 + "\n" }
        .joined()
    }

    /// Reads the series table (REQ-CAT-6): tab-separated text with the header `written`,
    /// `series`.
    ///
    /// - Parameters:
    ///   - url: The file, which may be missing.
    ///   - path: Its path from the repository's folder, for errors.
    /// - Returns: The one name of each series written in another way.
    /// - Throws: `PipelineError.unreadableFile` for a line that is not a row.
    internal static func series(_ url: URL, path: String) throws(PipelineError) -> [String: String]
    {
        guard FileManager.default.fileExists(atPath: url.path) else {
            return [:]
        }
        var names: [String: String] = [:]
        for (index, line) in try text(of: url, path: path).split(whereSeparator: \.isNewline)
            .enumerated()
        {
            let cells = line.split(separator: "\t", omittingEmptySubsequences: false)
                .map(String.init)
            guard cells.count == seriesHeader.count, !cells.contains(""),
                index > 0 || cells == seriesHeader,
                names.updateValue(cells[1], forKey: cells[0]) == nil
            else {
                throw .unreadableFile(file: path, reason: "line \(index + 1) is not a new row")
            }
        }
        names[seriesHeader[0]] = nil
        return names
    }

    /// Reads a file's text.
    ///
    /// - Parameters:
    ///   - url: The file.
    ///   - path: Its path from the repository's folder, for errors.
    /// - Returns: The text.
    /// - Throws: `PipelineError.missingInput` when it is missing or not UTF-8.
    private static func text(of url: URL, path: String) throws(PipelineError) -> String {
        guard let data = FileManager.default.contents(atPath: url.path),
            let text = String(data: data, encoding: .utf8)
        else {
            throw .missingInput(path)
        }
        return text
    }
}
