import Foundation

@testable import PronouncePipeline

/// A repository made for a test of `build`, with every input a build reads.
internal enum BuildFixture {
    /// The text of a list of Chinese names with no row (REQ-MRG-14).
    internal static let chineseList =
        PipelineConstants.chineseListColumns.joined(separator: "\t") + "\n"

    /// A repository with CMUdict, both name lists, the word list, the three test lists, and an
    /// empty override list and drop list.
    ///
    /// - Returns: The repository.
    /// - Throws: An error when a file cannot be written.
    internal static func root() throws -> TemporaryRoot {
        try root(overrides: "", adding: [:])
    }

    /// A repository with CMUdict, both name lists, the word list, the three test lists, an
    /// override list, and an empty drop list.
    ///
    /// - Parameter overrides: The override list's text; when it has lines, the manifest lists the
    ///   override list too (D-117).
    /// - Returns: The repository.
    /// - Throws: An error when a file cannot be written.
    internal static func root(overrides: String) throws -> TemporaryRoot {
        try root(overrides: overrides, adding: [:])
    }

    /// A repository with CMUdict, both name lists, the word list, the three test lists, an
    /// override list, an empty drop list, and any other sources.
    ///
    /// Both name lists are the fixture `first-names.xlsx`, which holds five names and one row
    /// that cannot be read.
    ///
    /// - Parameters:
    ///   - overrides: The override list's text; when it has lines, the manifest lists the
    ///     override list too (D-117).
    ///   - extra: More sources: each one's file name and bytes, by its code.
    /// - Returns: The repository.
    /// - Throws: An error when a file cannot be written.
    internal static func root(
        overrides: String, adding extra: [String: (name: String, data: Data)]
    ) throws -> TemporaryRoot {
        let root = try TemporaryRoot()
        let words = TestFiles.gzip(
            TestFiles.wordfreq([["lead"], ["because", "abbott"]]), name: nil)
        let surnames = "name,rank,count\nABBOTT,1,10\nSMITH,2,9\n"
        let given = "\"year\",\"name\",\"percent\",\"sex\"\n1880,\"John\",0.1,\"boy\"\n"
        let cities = "ID,STATE_CODE,CITY\n1,MA,\"Lead Abbott\"\n2,AK,Adak\n"
        var files: [String: (name: String, data: Data)] = [
            "cmudict": ("cmudict.dict", Fixture.data("cmudict.dict")),
            "census_last_names": ("l.xlsx", Fixture.data("first-names.xlsx")),
            "census_first_names": ("f.xlsx", Fixture.data("first-names.xlsx")),
            "word_frequency": ("w.gz", words),
            "test_surnames": ("s.csv", Data(surnames.utf8)),
            "test_given_names": ("g.csv", Data(given.utf8)),
            "test_cities": ("c.csv", Data(cities.utf8)),
        ]
        if !overrides.isEmpty {
            files["override"] = ("", Data())
        }
        files.merge(extra) { _, added in added }
        try root.writeManifest(files)
        for (code, file) in files where !file.name.isEmpty {
            try root.write(file.data, to: "data/raw/\(code)/\(file.name)")
        }
        try root.write(Data(overrides.utf8), to: "data/overrides.jsonl")
        try root.write(Data(dropList([]).utf8), to: PipelineConstants.dropListPath)
        try root.write(Data(chineseList.utf8), to: PipelineConstants.chineseListPath)
        try root.write(
            Data((PipelineConstants.mainSoundsColumns.joined(separator: "\t") + "\n").utf8),
            to: PipelineConstants.mainSoundsPath)
        return root
    }

    /// The text of a drop list: the header, then the rows (D-188).
    ///
    /// - Parameter rows: Each row's nine columns, in order.
    /// - Returns: The file's text.
    internal static func dropList(_ rows: [[String]]) -> String {
        ([PipelineConstants.dropListColumns] + rows)
            .map { $0.joined(separator: "\t") + "\n" }
            .joined()
    }

    /// The built dictionary's address.
    ///
    /// - Parameter root: The repository.
    /// - Returns: The address.
    internal static func dictionary(_ root: TemporaryRoot) -> URL {
        root.url.appendingPathComponent(PipelineConstants.dictionaryPath)
    }
}
