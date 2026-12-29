import Foundation
import PronounceKit

/// The list of entries to be taken as Chinese names (REQ-MRG-14, D-485, D-487).
///
/// It is `data/pinyin.tsv`: those that no source marks as Chinese (*Xiaohua*), and those that other
/// languages share but are mainly Chinese (*Wang*). The table's sound comes first in each.
///
/// The file is in git, with a header and one row for each entry, checked by hand. The reader is
/// strict: a row that is not as the format says fails the build with its line.
internal struct ChineseNames: Sendable, Hashable {
    /// A list with no rows.
    internal static let empty = Self(file: PipelineConstants.chineseListPath, lines: [:])

    /// The file's path, for messages.
    internal let file: String

    /// The line of each entry listed, from 1, by its spelling, kind, and context.
    private let lines: [ExactText: Int]

    /// The spellings that it lists.
    internal var spellings: [String] {
        lines.keys.compactMap { $0.text.split(separator: "\t").first.map(String.init) }
    }

    /// Reads the list of a repository.
    ///
    /// - Parameter root: The repository's folder.
    /// - Returns: The list.
    /// - Throws: `PipelineError.missingInput` when the file is missing or not UTF-8, and
    ///   `.invalidRecord` for a row that is not as the format says.
    internal static func read(root: URL) throws(PipelineError) -> Self {
        let path = PipelineConstants.chineseListPath
        guard
            let data = FileManager.default.contents(atPath: root.appendingPathComponent(path).path),
            let text = String(data: data, encoding: .utf8)
        else {
            throw .missingInput(path)
        }
        return try read(text, file: path)
    }

    /// Reads a list from its text.
    ///
    /// - Parameters:
    ///   - text: The file's text: the header, then one row on each line.
    ///   - file: The file's path, for messages.
    /// - Returns: The list.
    /// - Throws: `PipelineError.invalidRecord` with the line and what is wrong with it.
    internal static func read(_ text: String, file: String) throws(PipelineError) -> Self {
        let columns = PipelineConstants.chineseListColumns
        let rows = text.split(separator: "\n").map { line in
            line.split(separator: "\t", omittingEmptySubsequences: false).map(String.init)
        }
        guard rows.first == columns else {
            throw .invalidRecord(file: file, line: 1, reason: "the header is not \(columns)")
        }
        var listed: [ExactText: Int] = [:]
        for (index, row) in rows.enumerated().dropFirst() {
            let line = index + 1
            guard row.count == columns.count, let spelling = row.first, !spelling.isEmpty,
                EntryKind(code: row[1]) != nil,
                PipelineConstants.chineseListReasons.contains(row.last ?? "")
            else {
                throw .invalidRecord(file: file, line: line, reason: "the row is not \(columns)")
            }
            let entry = ExactText(row.dropLast().joined(separator: "\t"))
            guard listed.updateValue(line, forKey: entry) == nil else {
                throw .invalidRecord(file: file, line: line, reason: "an earlier row has the entry")
            }
        }
        return Self(file: file, lines: listed)
    }

    /// The line that lists an entry.
    ///
    /// - Parameter entry: The entry.
    /// - Returns: The line, from 1, or nil when none does.
    internal func line(of entry: Entry) -> Int? {
        lines[ExactText([entry.spelling, entry.kind.code, entry.context].joined(separator: "\t"))]
    }

    /// The first line that lists no entry of a dictionary.
    ///
    /// - Parameter found: The lines that do.
    /// - Returns: The line, or nil when every one does.
    internal func firstLine(notIn found: Set<Int>) -> Int? {
        lines.values.filter { !found.contains($0) }.min()
    }
}
