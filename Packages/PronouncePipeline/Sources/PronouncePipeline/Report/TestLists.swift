import Foundation

/// The nine test lists of the coverage table, read from the design notes' own lists in
/// `data/raw/` (REQ-OUT-3, D-116).
internal enum TestLists {
    /// How many words the first word list holds.
    private static let topWords = 10_000

    /// How many words the second word list holds.
    private static let moreWords = 100_000

    /// How many surnames the first surname list holds.
    private static let topSurnames = 10_000

    /// The state code of Massachusetts in the cities database.
    private static let massachusetts = "MA"

    /// Reads the lists.
    ///
    /// - Parameters:
    ///   - words: The word frequency list.
    ///   - root: The repository's folder.
    ///   - manifest: The manifest, which names each list's file.
    /// - Returns: The nine rows, in the design notes' order; the slang and loanword rows are empty
    ///   until the evaluation set (M18).
    /// - Throws: `PipelineError` when a list is missing or unreadable.
    internal static func read(words: WordFrequencyList, root: URL, manifest: Manifest)
        throws(PipelineError) -> [TestList]
    {
        let surnames = try table(
            PipelineConstants.testSurnames.rawValue, root: root, manifest: manifest)
        let given = try table(
            PipelineConstants.testGivenNames.rawValue, root: root, manifest: manifest)
        let cities = try table(
            PipelineConstants.testCities.rawValue, root: root, manifest: manifest)
        let surnameColumn = try surnames.table.column("name", file: surnames.file)
        let givenColumn = try given.table.column("name", file: given.file)
        let cityColumn = try cities.table.column("CITY", file: cities.file)
        let stateColumn = try cities.table.column("STATE_CODE", file: cities.file)
        let inMassachusetts = zip(cityColumn, stateColumn).filter { $0.1 == massachusetts }
        let lists: [(title: String, items: [String])] = [
            ("Top 10,000 English words", words.testWords(topWords)),
            ("Top 100,000 English words", words.testWords(moreWords)),
            ("Top 10,000 US surnames", Array(surnameColumn.prefix(topSurnames))),
            ("All 2000 Census surnames", surnameColumn),
            ("US given names", distinct(givenColumn)),
            ("US city and town names", distinct(cityColumn)),
            ("Massachusetts place names", distinct(inMassachusetts.map(\.0))),
            ("Recent slang terms", []),
            ("Food and culture loanwords", []),
        ]
        let places: Set = ["US city and town names", "Massachusetts place names"]
        return zip(lists, PipelineConstants.notesCoverage).map { list, notes in
            TestList(
                title: list.title,
                items: list.items,
                isPlace: places.contains(list.title),
                notes: notes
            )
        }
    }

    /// Reads one list's table from its folder under `data/raw/`.
    ///
    /// - Parameters:
    ///   - code: The list's manifest code.
    ///   - root: The repository's folder.
    ///   - manifest: The manifest.
    /// - Returns: The table and its file's path.
    /// - Throws: `PipelineError` when the list is not in the manifest, or its file is missing
    ///   or unreadable.
    private static func table(_ code: String, root: URL, manifest: Manifest)
        throws(PipelineError) -> (table: CSVTable, file: String)
    {
        let data = try RawFile.read(code, root: root, manifest: manifest)
        guard let text = String(data: data.bytes, encoding: .utf8) else {
            throw .unreadableFile(file: data.path, reason: "not UTF-8")
        }
        return (try CSVTable(text, file: data.path), data.path)
    }

    /// The distinct values, in code-point order.
    ///
    /// - Parameter values: The values.
    /// - Returns: Each value once.
    private static func distinct(_ values: [String]) -> [String] {
        Set(values).sorted { $0.precedesInCodePoints($1) }
    }
}
