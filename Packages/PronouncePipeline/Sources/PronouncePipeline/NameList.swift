/// A list of names with their ranks: the 2020 Census's last names or first names, which tell
/// names from words and give names their popularity (A-9, D-96, REQ-IMP-5, REQ-IDX-2).
internal struct NameList: Equatable {
    /// The header cell that ends the name column's title, as in "LAST NAME" and "FIRST NAME".
    private static let nameHeaderEnding = "NAME"

    /// The rank column's title.
    private static let rankHeader = "RANK"

    /// The closing row that totals every name too rare to list, which has no rank.
    private static let otherNamesRow = "ALL OTHER NAMES"

    /// The names, in the sheet's order, as the Census writes them (in capitals).
    internal let names: [NameListEntry]

    /// The rows that could not be read (REQ-IMP-2).
    internal let rejects: [RejectedRow]

    /// Reads a Census name list from its workbook's rows.
    ///
    /// The columns are found by their titles, not their places: the name column's title ends in
    /// NAME, and the rank's is RANK. Rows above the titles are skipped, and so is the closing ALL
    /// OTHER NAMES row. A row without a name or a whole rank is rejected; the other columns, the
    /// counts among them, are not read (R1-54).
    ///
    /// - Parameters:
    ///   - rows: The sheet's rows.
    ///   - file: The file's name, for the error.
    /// - Throws: `PipelineError.unreadableFile` when no row holds the two titles.
    internal init(rows: [[String]], file: String) throws(PipelineError) {
        guard let header = rows.firstIndex(where: Self.isHeader) else {
            throw .unreadableFile(
                file: file, reason: "no row holds the titles NAME and RANK")
        }
        let titles = rows[header]
        let nameColumn = titles.firstIndex { $0.hasSuffix(Self.nameHeaderEnding) } ?? 0
        let rankColumn = titles.firstIndex(of: Self.rankHeader) ?? 0
        var kept: [NameListEntry] = []
        var refused: [RejectedRow] = []
        for (offset, row) in rows.enumerated().dropFirst(header + 1) {
            let cell = { (column: Int) in row.indices.contains(column) ? row[column] : "" }
            let name = cell(nameColumn).trimmingSpaces
            if row.allSatisfy(\.isEmpty) || name == Self.otherNamesRow {
                continue
            }
            guard !name.isEmpty, let rank = Self.whole(cell(rankColumn)) else {
                let location = "row \(offset + 1)"
                let text = row.joined(separator: " ")
                refused.append(RejectedRow(location: location, reason: .malformedRow, text: text))
                continue
            }
            kept.append(NameListEntry(name: name, rank: rank))
        }
        names = kept
        rejects = refused
    }

    /// Whether a row holds the titles of the name and the rank.
    ///
    /// - Parameter row: The row.
    /// - Returns: True for the title row.
    private static func isHeader(_ row: [String]) -> Bool {
        row.contains { $0.hasSuffix(nameHeaderEnding) } && row.contains(rankHeader)
    }

    /// Reads a whole number, as a workbook may write one with a decimal point.
    ///
    /// - Parameter text: The cell's text.
    /// - Returns: The number, or nil when it is not a whole number.
    private static func whole(_ text: String) -> Int? {
        if let number = Int(text) {
            return number
        }
        guard let number = Double(text), number.rounded() == number, number.isFinite else {
            return nil
        }
        return Int(number)
    }
}
