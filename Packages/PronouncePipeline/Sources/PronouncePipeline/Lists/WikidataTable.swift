import Foundation

/// The rows of a Wikidata query's answer as a table with tabs, the form of the large ones (D-475).
internal struct WikidataTable {
    /// A text with the language it is tagged with, as `"高橋"@ja`.
    internal struct Label: Equatable {
        /// The text.
        internal let text: String

        /// The language's tag, or no text.
        internal let tag: String
    }

    /// How an item of Wikidata begins, which ends with its number.
    private static let itemStart = "<http://www.wikidata.org/entity/"

    /// How many cells a row of two has.
    internal static let twoColumns = 2

    /// How many cells a row of three has.
    internal static let threeColumns = 3

    /// The place of the last cell in a row of three.
    internal static let third = 2

    /// The cells of each row, the heading left out.
    internal let rows: [[Substring]]

    /// Reads an answer.
    ///
    /// - Parameters:
    ///   - data: Its bytes.
    ///   - file: Its path, for errors.
    ///   - columns: How many cells each row has.
    /// - Throws: `PipelineError.unreadableFile` when a row has another number of cells, or there
    ///   is none, as when the service answers with an error.
    internal init(_ data: Data, file: String, columns: Int) throws(PipelineError) {
        guard let text = String(data: data, encoding: .utf8) else {
            throw .unreadableFile(file: file, reason: "not UTF-8")
        }
        var read: [[Substring]] = []
        for line in text.split(separator: "\n").dropFirst() {
            let cells = line.split(separator: "\t", omittingEmptySubsequences: false)
            guard cells.count == columns else {
                throw .unreadableFile(
                    file: file, reason: "row \(read.count + 1) has \(cells.count) cells")
            }
            read.append(cells)
        }
        guard !read.isEmpty else {
            throw .unreadableFile(file: file, reason: "it has no row")
        }
        rows = read
    }

    /// An item's number, such as `Q1000`, or nil for a value that is no item.
    ///
    /// - Parameter cell: The cell.
    /// - Returns: The number.
    internal static func item(_ cell: Substring) -> Substring? {
        cell.hasPrefix(itemStart) ? cell.dropFirst(itemStart.count).dropLast() : nil
    }

    /// A text with its tag.
    ///
    /// - Parameter cell: The cell.
    /// - Returns: The text and its tag; the whole cell without a tag when it has no quotation
    ///   marks.
    internal static func label(_ cell: Substring) -> Label {
        guard cell.first == "\"", let end = cell.lastIndex(of: "\""), end > cell.startIndex else {
            return Label(text: String(cell), tag: "")
        }
        let text = cell[cell.index(after: cell.startIndex)..<end]
        return Label(text: String(text), tag: String(cell[end...].dropFirst().drop { $0 == "@" }))
    }

    /// A person's name or a name's label without what stands in parentheses after it.
    ///
    /// - Parameter label: The label, such as "Wei (surname)".
    /// - Returns: The name.
    internal static func bare(_ label: String) -> String {
        label.replacing(/\s*\([^)]*\)/, with: "").trimmingCharacters(in: .whitespaces)
    }
}
