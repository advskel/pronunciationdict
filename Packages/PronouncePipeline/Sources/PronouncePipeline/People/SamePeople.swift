import Foundation

/// The people whom the app has under another spelling than Wikidata, `data/direct/same-people.tsv`
/// (D-523), each pair read by hand, since a like name is often another person.
///
/// The file is in git, with a header and a row for each spelling: Wikidata's name, the app's, and
/// why the row is there. The reader is strict: a row that is not as the format says fails the
/// build with its line.
internal struct SamePeople: Sendable {
    /// Why a person is in the table.
    internal enum Reason: String, Sendable {
        /// A pronunciation guide says the whole name, spelled otherwise: one card for both.
        case guided = "guide"

        /// The app has the person under the title of the article: found under both spellings.
        case titled = "title"
    }

    /// One row.
    internal struct Row: Sendable {
        /// The line of the file, from 1.
        internal let line: Int

        /// The name as Wikidata has it.
        internal let name: String

        /// The name as the app has it.
        internal let known: String

        /// Why it is there.
        internal let reason: Reason
    }

    /// No rows.
    internal static let empty = Self(rows: [])

    /// The rows, in the file's order.
    internal let rows: [Row]

    /// Reads the table of a repository.
    ///
    /// - Parameter root: The repository's folder.
    /// - Returns: The table; no rows when the repository has none.
    /// - Throws: `PipelineError.invalidRecord` for a row that is not as the format says.
    internal static func read(root: URL) throws(PipelineError) -> Self {
        let path = PipelineConstants.samePeoplePath
        guard
            let data = FileManager.default.contents(atPath: root.appendingPathComponent(path).path)
        else {
            return .empty
        }
        return try read(String(bytes: data, encoding: .utf8) ?? "", file: path)
    }

    /// Reads the table from its text.
    ///
    /// - Parameters:
    ///   - text: The file's text.
    ///   - file: The file's path, for messages.
    /// - Returns: The table.
    /// - Throws: `PipelineError.invalidRecord` with the line and what is wrong with it.
    internal static func read(_ text: String, file: String) throws(PipelineError) -> Self {
        let lines = text.split(separator: "\n").map { line in
            line.split(separator: "\t", omittingEmptySubsequences: false).map(String.init)
        }
        let columns = PipelineConstants.samePeopleColumns
        guard lines.first == columns else {
            throw .invalidRecord(file: file, line: 1, reason: "the header is not \(columns)")
        }
        var found: [Row] = []
        for (index, cells) in lines.enumerated().dropFirst() {
            guard cells.count == columns.count, let reason = cells.last.flatMap(Reason.init),
                !cells[0].isEmpty, !cells[1].isEmpty,
                !found.contains(where: { $0.known == cells[1] })
            else {
                throw .invalidRecord(
                    file: file, line: index + 1, reason: "the row is not \(columns), or is twice")
            }
            found.append(Row(line: index + 1, name: cells[0], known: cells[1], reason: reason))
        }
        return Self(rows: found)
    }
}
