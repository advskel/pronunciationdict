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
    /// - Returns: The nine rows, in the design notes' order. The slang and loanword rows are the
    ///   evaluation set's (D-116), empty when the repository has none; the notes measured their
    ///   own lists, which are lost, so these rows carry no figures of the notes.
    /// - Throws: `PipelineError` when a list is missing or unreadable, or the evaluation set
    ///   cannot be read.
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
            ("Slang of the evaluation set", evaluation(.slang, root: root)),
            ("Loanwords of the evaluation set", evaluation(.loanword, root: root)),
        ]
        let places: Set = ["US city and town names", "Massachusetts place names"]
        let fromNotes = PipelineConstants.notesCoverage.prefix(PipelineConstants.notesLists)
        let notes = Array(fromNotes) + Array(repeating: [], count: lists.count - fromNotes.count)
        return zip(lists, notes).map { list, notes in
            TestList(
                title: list.title,
                items: list.items,
                isPlace: places.contains(list.title),
                notes: notes
            )
        }
    }

    /// The spellings of one category of the evaluation set, in code-point order (D-116).
    ///
    /// - Parameters:
    ///   - category: The category.
    ///   - root: The repository's folder.
    /// - Returns: The spellings; none when the repository has no evaluation set, as a test's
    ///   folder may not.
    private static func evaluation(_ category: EvaluationCategory, root: URL) -> [String] {
        let items = (try? EvaluationSet.read(root: root)) ?? []
        return distinct(items.filter { $0.category == category }.map(\.record.spelling))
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
