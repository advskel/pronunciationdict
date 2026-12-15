import Foundation

/// Collects a sheet's rows as text: a shared-text cell (`t="s"`) is looked up, an inline-text
/// cell keeps its `<t>`, and any other cell keeps its `<v>` as written.
internal final class SheetParser: NSObject, XMLParserDelegate {
    /// The number of letters in the alphabet, the base of column names.
    private static let letters = 26

    /// The code of the first column letter.
    private static let firstLetter = Unicode.Scalar("A").value

    /// The code of the last column letter.
    private static let lastLetter = Unicode.Scalar("Z").value

    /// The index of a workbook's last column, XFD, from 0: Excel has 16,384 columns.
    private static let lastColumn = 16_383

    /// The rows, each from column A.
    internal private(set) var rows: [[String]] = []

    /// Why the sheet could not be read, if it could not.
    internal private(set) var failure: String?

    /// The workbook's shared text.
    private let sharedStrings: [String]

    /// The cells of the row being read, by column index from 0.
    private var row: [Int: String] = [:]

    /// The column of the cell being read.
    private var column = 0

    /// The type of the cell being read, from its `t` attribute.
    private var cellType = ""

    /// The text of the cell being read.
    private var value = ""

    /// Whether the parser is inside a `<v>` or an inline `<t>`.
    private var isInValue = false

    /// Makes a parser for one sheet.
    ///
    /// - Parameter sharedStrings: The workbook's shared text.
    internal init(sharedStrings: [String]) {
        self.sharedStrings = sharedStrings
    }

    /// Turns a cell reference such as `B12` into its column index from 0.
    ///
    /// - Parameter reference: The reference.
    /// - Returns: The index, or nil when the reference has no letters or names a column past XFD,
    ///   the last a workbook has (R1-36).
    internal static func column(of reference: String) -> Int? {
        var index = 0
        var hasLetter = false
        for scalar in reference.unicodeScalars {
            guard (firstLetter...lastLetter).contains(scalar.value) else {
                break
            }
            index = index * letters + Int(scalar.value - firstLetter) + 1
            // Stop before the number can overflow or ask for a row of millions of cells.
            guard index - 1 <= lastColumn else {
                return nil
            }
            hasLetter = true
        }
        return hasLetter ? index - 1 : nil
    }

    // XMLParserDelegate fixes this signature, so some of its parameters go unused.
    /// Notes the start of an element.
    ///
    /// - Parameters:
    ///   - parser: The parser, stopped when a cell reference names no column.
    ///   - elementName: The element's name.
    ///   - namespaceURI: Its namespace.
    ///   - qName: Its qualified name.
    ///   - attributeDict: Its attributes.
    internal func parser(
        _ parser: XMLParser,
        didStartElement elementName: String,
        namespaceURI: String?,  // swiftlint:disable:this unused_parameter
        qualifiedName qName: String?,  // swiftlint:disable:this unused_parameter
        attributes attributeDict: [String: String]
    ) {
        switch elementName {
        case "row":
            row = [:]

        case "c":
            if let reference = attributeDict["r"] {
                // A reference that names no column a workbook can have fails the sheet
                // (REQ-PIPE-3, R1-36).
                guard let found = Self.column(of: reference) else {
                    failure = "a cell reference \(reference) names no column from A to XFD"
                    parser.abortParsing()
                    return
                }
                column = found
            } else {
                column = (row.keys.max() ?? -1) + 1
            }
            cellType = attributeDict["t"] ?? ""
            value = ""

        case "v", "t":
            isInValue = true

        default:
            break
        }
    }

    // XMLParserDelegate fixes this signature, so some of its parameters go unused.
    /// Notes the end of an element.
    ///
    /// - Parameters:
    ///   - parser: The parser.
    ///   - elementName: The element's name.
    ///   - namespaceURI: Its namespace.
    ///   - qName: Its qualified name.
    internal func parser(
        _ parser: XMLParser,
        didEndElement elementName: String,
        namespaceURI: String?,  // swiftlint:disable:this unused_parameter
        qualifiedName qName: String?  // swiftlint:disable:this unused_parameter
    ) {
        switch elementName {
        case "v", "t":
            isInValue = false

        case "c":
            endCell(parser)

        case "row":
            let width = (row.keys.max() ?? -1) + 1
            rows.append((0..<width).map { row[$0] ?? "" })

        default:
            break
        }
    }

    // XMLParserDelegate fixes this signature, so some of its parameters go unused.
    /// Keeps the text of a value.
    ///
    /// - Parameters:
    ///   - parser: The parser.
    ///   - string: The text.
    internal func parser(
        _ parser: XMLParser,  // swiftlint:disable:this unused_parameter
        foundCharacters string: String
    ) {
        if isInValue {
            value += string
        }
    }

    /// Stores the cell just read, looking up shared text.
    ///
    /// - Parameter parser: The parser, stopped when a shared-text index is out of range.
    private func endCell(_ parser: XMLParser) {
        guard cellType == "s" else {
            row[column] = value
            return
        }
        guard let index = Int(value), sharedStrings.indices.contains(index) else {
            failure = "a cell points to shared text \(value), which does not exist"
            parser.abortParsing()
            return
        }
        row[column] = sharedStrings[index]
    }

    /// Ends the parser's life; it holds nothing to release.
    deinit {
        // Nothing to release.
    }
}
