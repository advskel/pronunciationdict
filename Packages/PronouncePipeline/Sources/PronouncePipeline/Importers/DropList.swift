import Foundation
import PronounceKit

/// The drop list, `data/drops.tsv`: the pronunciations the merge removes because they are wrong
/// in their source and no rule catches them (REQ-MRG-10, D-188).
///
/// The file is in git, with a header and one row for each pronunciation. Every row is approved
/// by the owner, so the reader is strict: a row that is not as the format says fails the build
/// with its line, as an invalid override line does (REQ-IMP-2).
internal struct DropList: Sendable, Hashable {
    /// What is wrong with a row of the drop list.
    internal enum Problem: Error, Equatable, Sendable, CustomStringConvertible {
        /// The row has the wrong number of columns: how many it has.
        case columns(Int)

        /// A column is empty or not as the format says: its name and its text.
        case field(String, String)

        /// An earlier row names the same pronunciation of the same entry.
        case repeated

        /// The problem in words.
        internal var description: String {
            switch self {
            case .columns(let count):
                "the row has \(count) columns, not \(PipelineConstants.dropListColumns.count)"

            case .field(let name, let text):
                text.isEmpty
                    ? "the column \(name) is empty where the format needs it"
                    : "the column \(name) cannot be \"\(text)\""

            case .repeated:
                "an earlier row names the same pronunciation of the same entry"
            }
        }
    }

    /// A list with no rows, for a merge that drops nothing.
    internal static let empty = Self(file: PipelineConstants.dropListPath, rows: [])

    /// How a date checked is written: YYYY-MM-DD.
    private static let dateFormat = Date.ISO8601FormatStyle().year().month().day()

    /// The header line.
    private static let header = PipelineConstants.dropListColumns.joined(separator: "\t")

    /// The columns that may not be empty in any row.
    private static let neededColumns = ["spelling", "ipa", "reason"]

    /// The file's path from the repository's root, for messages.
    internal let file: String

    /// The rows, in the file's order.
    internal let rows: [DropRow]

    /// Reads the drop list of a repository.
    ///
    /// - Parameter root: The repository's folder.
    /// - Returns: The list.
    /// - Throws: `PipelineError.missingInput` when the file is missing or not UTF-8, and
    ///   `.invalidRecord` for a header or a row that is not as the format says.
    internal static func read(root: URL) throws(PipelineError) -> Self {
        let path = PipelineConstants.dropListPath
        guard
            let data = FileManager.default.contents(atPath: root.appendingPathComponent(path).path),
            let text = String(data: data, encoding: .utf8)
        else {
            throw .missingInput(path)
        }
        return try read(text, file: path)
    }

    /// Reads a drop list from its text.
    ///
    /// The first line is the header, exactly; every other line is one row, and the file ends
    /// with a line end. No two rows name the same pronunciation of the same entry.
    ///
    /// - Parameters:
    ///   - text: The file's text.
    ///   - file: The file's path, for messages.
    /// - Returns: The list.
    /// - Throws: `PipelineError.invalidRecord` with the line and what is wrong with it.
    internal static func read(_ text: String, file: String) throws(PipelineError) -> Self {
        var lines = text.split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
        if lines.last?.isEmpty == true {
            lines.removeLast()
        }
        guard lines.first == header else {
            let columns = PipelineConstants.dropListColumns.joined(separator: ", ")
            throw .invalidRecord(
                file: file, line: 1, reason: "the header is not the columns \(columns), tabbed")
        }
        var listed: [DropRow] = []
        var seen: Set<ExactText> = []
        for (index, line) in lines.enumerated().dropFirst() {
            let fields = line.split(separator: "\t", omittingEmptySubsequences: false)
                .map(String.init)
            do throws(Problem) {
                let row = try row(fields, line: index + 1)
                let target = fields.prefix(PipelineConstants.dropListTargetColumns)
                guard seen.insert(ExactText(target.joined(separator: "\t"))).inserted else {
                    throw Problem.repeated
                }
                listed.append(row)
            } catch {
                throw .invalidRecord(file: file, line: index + 1, reason: error.description)
            }
        }
        return Self(file: file, rows: listed)
    }

    /// Reads one row.
    ///
    /// - Parameters:
    ///   - fields: The row's columns.
    ///   - line: The row's line, from 1.
    /// - Returns: The row.
    /// - Throws: `Problem` for the first column that is not as the format says.
    private static func row(_ fields: [String], line: Int) throws(Problem) -> DropRow {
        let columns = PipelineConstants.dropListColumns
        guard fields.count == columns.count else {
            throw .columns(fields.count)
        }
        let named = Dictionary(zip(columns, fields)) { first, _ in first }
        let field = { (name: String) in named[name] ?? "" }
        for name in neededColumns where field(name).isEmpty {
            throw .field(name, "")
        }
        guard let kind = EntryKind(code: field("kind")) else {
            throw .field("kind", field("kind"))
        }
        // A specific entry is named by its context; a word or a name has none (REQ-ENT-2).
        guard field("context").isEmpty != kind.isSpecific else {
            throw .field("context", field("context"))
        }
        guard let language = LanguageTag(field("lang")) else {
            throw .field("lang", field("lang"))
        }
        let source = SourceCode(rawValue: field("source"))
        guard PipelineConstants.sourceProfiles[source] != nil else {
            throw .field("source", field("source"))
        }
        guard isLink(field("link")) else {
            throw .field("link", field("link"))
        }
        guard (try? dateFormat.parse(field("checked"))) != nil else {
            throw .field("checked", field("checked"))
        }
        return DropRow(
            line: line,
            spelling: field("spelling"),
            kind: kind,
            context: field("context"),
            language: language,
            ipa: field("ipa"),
            source: source,
            reason: field("reason"),
            link: field("link"),
            checked: field("checked")
        )
    }

    /// Whether a text is a link as the format asks: `https`, with something after it, and no
    /// space (D-182, D-188).
    ///
    /// - Parameter text: The column's text.
    /// - Returns: True for such a link.
    private static func isLink(_ text: String) -> Bool {
        text.hasPrefix(PipelineConstants.overrideLinkPrefix)
            && text.count > PipelineConstants.overrideLinkPrefix.count
            && !text.contains(where: \.isWhitespace)
    }
}
