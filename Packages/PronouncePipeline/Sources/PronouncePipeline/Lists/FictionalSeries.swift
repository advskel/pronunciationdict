/// The series each of Wikidata's universes is shown as, and which of its names count (D-403):
/// `data/fictional-series.tsv`, and a rule for the universes it does not list.
internal struct FictionalSeries: Sendable {
    /// Which names of a universe are listed.
    internal enum Scope: String, Sendable {
        /// Every name.
        case every = "every"

        /// The names with an article in a Wikipedia edition.
        case known = "known"

        /// The same, as mythical names, without a series.
        case myth = "myth"

        /// None.
        case nothing = "none"
    }

    /// The table's header.
    private static let header = ["universe", "series", "scope"]

    /// What may follow a series' name in a universe's label.
    private static let endings = [
        " fictional universe", " universe", " Universe", " multiverse", " Multiverse",
    ]

    /// What may come before a series' name in a universe's label.
    private static let openings = ["fictional universe of ", "universe of "]

    /// The table's rows, by universe.
    private let rows: [String: (series: String, scope: Scope)]

    /// Reads the table.
    ///
    /// - Parameters:
    ///   - text: Tab-separated text with the header `universe`, `series`, `scope`.
    ///   - file: The file's path, for errors.
    /// - Throws: `PipelineError.unreadableFile` for a line that is not a new row.
    internal init(text: String, file: String) throws(PipelineError) {
        var read: [String: (series: String, scope: Scope)] = [:]
        for (index, line) in text.split(whereSeparator: \.isNewline).enumerated() {
            let cells = line.split(separator: "\t", omittingEmptySubsequences: false)
                .map(String.init)
            if index == 0, cells == Self.header {
                continue
            }
            guard index > 0, cells.count == Self.header.count,
                let scope = cells.last.flatMap(Scope.init(rawValue:)),
                read.updateValue((cells[1], scope), forKey: cells[0]) == nil
            else {
                throw .unreadableFile(file: file, reason: "line \(index + 1) is not a new row")
            }
        }
        rows = read
    }

    /// The series and the scope of a universe: the table's, or for one it does not list the
    /// label without the word universe, with the names Wikipedia has.
    ///
    /// - Parameter universe: The universe's label.
    /// - Returns: The series and the scope.
    internal func series(of universe: String) -> (series: String, scope: Scope) {
        if let row = rows[universe] {
            return row
        }
        var series = universe
        if let opening = Self.openings.first(where: series.hasPrefix) {
            series.removeFirst(opening.count)
        }
        if let ending = Self.endings.first(where: series.hasSuffix) {
            series.removeLast(ending.count)
        }
        return (series, .known)
    }
}
