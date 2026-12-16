import Foundation
import PronounceKit

/// The sources each line of the override list was checked against,
/// `data/overrides-sources.tsv` (D-182).
///
/// The file is in git but never in the dictionary or the app. It has a header and one row for
/// each line of the list, which repeats the line's spelling, kind, context, and pronunciations
/// and gives two independent sources, at most one of them Wikipedia or Wiktionary, each with
/// its link and its words, and the date the line was checked. A gate test reads both files, so
/// a pronunciation changed without a new check fails the gate.
internal enum OverrideEvidence {
    /// What is wrong between the override list and its evidence file (D-182).
    internal enum Problem: Equatable, Sendable, CustomStringConvertible {
        /// A row has the wrong number of columns.
        case columns(row: Int)

        /// The first line is not the header of `PipelineConstants.overrideEvidenceColumns`.
        case header

        /// A row has no line in the list.
        case missingLine(String)

        /// A line of the list has no row.
        case missingRow(String)

        /// A row's pronunciations are not its line's.
        case pronunciations(String)

        /// Two rows name the same line.
        case repeatedRow(String)

        /// A row's sources break a rule of D-182: the same source twice, two wikis, a link
        /// that is not `https`, a missing quote, or no date.
        case sources(String)

        /// The problem in words, for a failing test.
        internal var description: String {
            switch self {
            case .columns(let row):
                "row \(row) has the wrong number of columns"

            case .header:
                "the header is not \(PipelineConstants.overrideEvidenceColumns)"

            case .missingLine(let line):
                "no line for the row \(line)"

            case .missingRow(let line):
                "no row for the line \(line)"

            case .pronunciations(let line):
                "the pronunciations differ for \(line)"

            case .repeatedRow(let line):
                "more than one row for \(line)"

            case .sources(let line):
                "the sources break D-182 for \(line)"
            }
        }
    }

    /// The columns of each source in a row: its name, its link, and its words.
    private static let sourceColumns = [
        (column("source_1"), column("link_1"), column("says_1")),
        (column("source_2"), column("link_2"), column("says_2")),
    ]

    /// The column of the date checked.
    private static let checkedColumn = column("checked")

    /// The column of the pronunciations.
    private static let pronunciationsColumn = column("pronunciations")

    /// The columns that name a line: its spelling, kind, and context.
    private static let lineColumns = column("spelling")...column("context")

    /// What joins the parts of a line's name in a problem.
    private static let lineSeparator = " | "

    /// How a date checked is written: YYYY-MM-DD.
    private static let dateFormat = Date.ISO8601FormatStyle().year().month().day()

    /// The place of a column in a row.
    ///
    /// - Parameter name: The column's name, one of `PipelineConstants.overrideEvidenceColumns`.
    /// - Returns: Its index.
    private static func column(_ name: String) -> Int {
        PipelineConstants.overrideEvidenceColumns.firstIndex(of: name) ?? 0
    }

    /// Reads both files from the repository and compares them.
    ///
    /// - Parameter root: The repository's folder.
    /// - Returns: Every problem, in the order found; none when the files agree.
    /// - Throws: `PipelineError.missingInput` when a file is missing, and `.invalidRecord` for
    ///   an invalid line of the list.
    internal static func problems(root: URL) throws(PipelineError) -> [Problem] {
        let path = PipelineConstants.overrideEvidencePath
        guard
            let data = FileManager.default.contents(atPath: root.appendingPathComponent(path).path),
            let evidence = String(data: data, encoding: .utf8)
        else {
            throw .missingInput(path)
        }
        return problems(records: try OverrideImporter.records(root: root), evidence: evidence)
    }

    /// Compares the override list with its evidence file (D-182).
    ///
    /// - Parameters:
    ///   - records: The list's records, in order.
    ///   - evidence: The evidence file's text.
    /// - Returns: Every problem, in the order found; none when they agree.
    internal static func problems(records: [Record], evidence: String) -> [Problem] {
        var rows = evidence.split(separator: "\n", omittingEmptySubsequences: true)
            .map { $0.split(separator: "\t", omittingEmptySubsequences: false).map(String.init) }
        guard rows.first == PipelineConstants.overrideEvidenceColumns else {
            return [.header]
        }
        rows.removeFirst()
        var problems: [Problem] = []
        var byLine: [String: [String]] = [:]
        for (index, row) in rows.enumerated() {
            guard row.count == PipelineConstants.overrideEvidenceColumns.count else {
                problems.append(.columns(row: index + 1))
                continue
            }
            let line = row[lineColumns].joined(separator: lineSeparator)
            guard byLine[line] == nil else {
                problems.append(.repeatedRow(line))
                continue
            }
            byLine[line] = row
            if !sourcesAreSound(row) {
                problems.append(.sources(line))
            }
        }
        for record in records {
            let line = [record.spelling, record.kind.code, record.context]
                .joined(separator: lineSeparator)
            guard let row = byLine.removeValue(forKey: line) else {
                problems.append(.missingRow(line))
                continue
            }
            let ipa = record.pronunciations.map(\.ipa)
                .joined(separator: PipelineConstants.overrideEvidenceSeparator)
            if row[pronunciationsColumn] != ipa {
                problems.append(.pronunciations(line))
            }
        }
        problems += byLine.keys
            .sorted { $0.unicodeScalars.lexicographicallyPrecedes($1.unicodeScalars) }
            .map(Problem.missingLine)
        return problems
    }

    /// Whether a row's sources keep the rules of D-182: two different sources, at most one of
    /// them a wiki, each with an `https` link and its words, and a date checked.
    ///
    /// - Parameter row: The row's columns.
    /// - Returns: True when the row keeps them.
    private static func sourcesAreSound(_ row: [String]) -> Bool {
        let names = sourceColumns.map { row[$0.0] }
        let wikis = names.filter(PipelineConstants.overrideWikis.contains).count
        let filled = sourceColumns.allSatisfy { name, link, says in
            !row[name].isEmpty && !row[says].isEmpty
                && row[link].hasPrefix(PipelineConstants.overrideLinkPrefix)
        }
        return filled && Set(names).count == names.count && wikis <= 1
            && (try? dateFormat.parse(row[checkedColumn])) != nil
    }
}
