/// A table read from a CSV file with a header row, quoted as RFC 4180 allows: the report's test
/// lists (D-116).
internal struct CSVTable {
    /// The quote character.
    private static let quote: Character = "\""

    /// The field separator.
    private static let comma: Character = ","

    /// The columns' titles.
    internal let header: [String]

    /// The rows after the header, each with one field for each title.
    internal let rows: [[String]]

    /// Reads a table.
    ///
    /// - Parameters:
    ///   - text: The file's text.
    ///   - file: The file's path, for errors.
    /// - Throws: `PipelineError.unreadableFile` when there is no header, a quote is not closed,
    ///   or a row has a different number of fields.
    internal init(_ text: String, file: String) throws(PipelineError) {
        let records = try Self.records(of: text, file: file)
        guard let titles = records.first else {
            throw .unreadableFile(file: file, reason: "no header row")
        }
        for (number, row) in records.enumerated() where row.count != titles.count {
            throw .unreadableFile(
                file: file, reason: "row \(number + 1) has \(row.count) fields, not \(titles.count)"
            )
        }
        header = titles
        rows = Array(records.dropFirst())
    }

    /// Splits a file's text into records of fields, undoing RFC 4180's quotes.
    ///
    /// - Parameters:
    ///   - text: The file's text.
    ///   - file: The file's path, for errors.
    /// - Returns: The records, the header first.
    /// - Throws: `PipelineError.unreadableFile` when a quoted field is not closed.
    private static func records(of text: String, file: String) throws(PipelineError) -> [[String]] {
        var records: [[String]] = []
        var record: [String] = []
        var field = ""
        var isQuoted = false
        let characters = Array(text)
        var index = 0
        while index < characters.count {
            let character = characters[index]
            index += 1
            if isQuoted {
                if character != quote {
                    field.append(character)
                } else if index < characters.count, characters[index] == quote {
                    // A quote inside a quoted field is written twice.
                    field.append(character)
                    index += 1
                } else {
                    isQuoted = false
                }
                continue
            }
            switch character {
            case quote where field.isEmpty:
                isQuoted = true

            case comma:
                record.append(field)
                field = ""

            case "\n", "\r\n":
                records.append(record + [field])
                record = []
                field = ""

            default:
                field.append(character)
            }
        }
        guard !isQuoted else {
            throw .unreadableFile(file: file, reason: "a quoted field is not closed")
        }
        if !field.isEmpty || !record.isEmpty {
            records.append(record + [field])
        }
        return records
    }

    /// The values of one column.
    ///
    /// - Parameters:
    ///   - title: The column's title.
    ///   - file: The file's path, for errors.
    /// - Returns: The column's value in each row, in order.
    /// - Throws: `PipelineError.unreadableFile` when no column has that title.
    internal func column(_ title: String, file: String) throws(PipelineError) -> [String] {
        guard let index = header.firstIndex(of: title) else {
            throw .unreadableFile(file: file, reason: "no column \(title)")
        }
        return rows.map { $0[index] }
    }
}
