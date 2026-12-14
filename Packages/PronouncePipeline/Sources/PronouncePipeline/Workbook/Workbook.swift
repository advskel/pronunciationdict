import Foundation

/// Reads the first sheet of an Excel workbook as rows of text, as the Census publishes its name
/// lists (D-96).
///
/// A workbook is a zip file of XML: the text of every cell that holds text is in
/// `xl/sharedStrings.xml`, and the first sheet is `xl/worksheets/sheet1.xml`.
internal enum Workbook {
    /// The member that holds the shared text.
    private static let sharedStringsPath = "xl/sharedStrings.xml"

    /// The member that holds the first sheet.
    private static let firstSheetPath = "xl/worksheets/sheet1.xml"

    /// Reads the first sheet.
    ///
    /// - Parameters:
    ///   - data: The workbook's bytes.
    ///   - file: The file's name, for the error.
    /// - Returns: Each row's cells as text, from column A, with an empty string for an empty
    ///   cell; rows in the sheet's order.
    /// - Throws: `PipelineError.unreadableFile` when it is not a workbook this reader supports.
    internal static func rows(of data: Data, file: String) throws(PipelineError) -> [[String]] {
        let sheetData: Data
        let shared: [String]
        do {
            let archive = try ZipArchive(data: data)
            sheetData = try archive.member(firstSheetPath)
            shared = try sharedStrings(archive)
        } catch {
            throw .unreadableFile(file: file, reason: error.description)
        }
        let sheet = SheetParser(sharedStrings: shared)
        let parser = XMLParser(data: sheetData)
        parser.delegate = sheet
        guard parser.parse(), sheet.failure == nil else {
            let reason = sheet.failure ?? "the sheet is not valid XML"
            throw .unreadableFile(file: file, reason: reason)
        }
        return sheet.rows
    }

    /// Reads the shared text, which a workbook without text cells may lack.
    ///
    /// - Parameter archive: The workbook.
    /// - Returns: The shared text, in order.
    /// - Throws: `ZipError` when the member is damaged.
    private static func sharedStrings(_ archive: ZipArchive) throws(ZipError) -> [String] {
        let data: Data
        do {
            data = try archive.member(sharedStringsPath)
        } catch .missingMember {
            return []
        }
        let strings = SharedStringsParser()
        let parser = XMLParser(data: data)
        parser.delegate = strings
        guard parser.parse() else {
            throw .damaged
        }
        return strings.strings
    }
}
