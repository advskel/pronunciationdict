import Foundation
import Testing

@testable import PronounceGate

/// Tests that every data file in git has its license, credit, and change note in
/// `licenses/DATA.md` (REQ-LIC-6, D-205).
internal struct DataLicensesTests {
    /// The repository's folder, found from this file's place in it.
    private static let root = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .deletingLastPathComponent()

    /// The file that maps each data path to its license.
    private static let mapPath = "licenses/DATA.md"

    /// The folders whose every file is data, apart from a placeholder that keeps a folder in git.
    private static let dataFolders = ["data/", "App/Resources/"]

    /// The name of the empty file that keeps an ignored folder in git.
    private static let placeholder = ".gitkeep"

    /// The packages' folder, under which each package's `Tests` folder may hold test fixtures.
    private static let packagesFolder = "Packages/"

    /// The folder of a package's tests, below the package's own folder.
    private static let testsFolder = "/Tests/"

    /// Files in a package's tests that are code or settings, not data.
    private static let testCodeSuffixes = [".swift", ".swiftlint.yml"]

    /// Whether the repository's folder is a git working tree of its own, so that `git ls-files`
    /// lists its files; a copy made by `make check-faults` under `.build/` is not (R1-43).
    internal static let isRepository: Bool = {
        let result = try? ProcessCommandRunner().run([
            "git", "-C", root.path, "rev-parse", "--show-toplevel",
        ])
        guard let result, result.status == 0 else {
            return false
        }
        let top = result.output.trimmingCharacters(in: .whitespacesAndNewlines)
        return URL(fileURLWithPath: top).resolvingSymlinksInPath().path
            == root.resolvingSymlinksInPath().path
    }()

    /// Whether a file of the repository is data, which needs a row in the map.
    ///
    /// - Parameter path: The file's path from the repository's folder.
    /// - Returns: Whether it is data: a file under `data/` or `App/Resources/` other than a
    ///   placeholder, or a file in a package's tests that is not code or settings.
    private static func isData(_ path: String) -> Bool {
        if path.hasSuffix("/" + placeholder) {
            return false
        }
        if dataFolders.contains(where: path.hasPrefix) {
            return true
        }
        guard path.hasPrefix(packagesFolder), path.contains(testsFolder) else {
            return false
        }
        return !testCodeSuffixes.contains(where: path.hasSuffix)
    }

    /// The paths the map covers: the first code span of each table row.
    ///
    /// - Parameter map: The map's text.
    /// - Returns: Each path that starts a row.
    private static func coveredPaths(in map: String) -> Set<String> {
        let rows = map.split(separator: "\n").filter { $0.hasPrefix("| `") }
        let paths = rows.compactMap { row in
            row.split(separator: "`", omittingEmptySubsequences: false).dropFirst().first
        }
        return Set(paths.map(String.init))
    }

    /// The data files that the map leaves out.
    ///
    /// - Parameters:
    ///   - files: The files tracked in git, by path from the repository's folder.
    ///   - map: The map's text.
    /// - Returns: Each data file with no row, in the order given; a row for a folder, ending in
    ///   a slash, covers every file under it.
    private static func uncovered(_ files: [String], map: String) -> [String] {
        let covered = coveredPaths(in: map)
        let folders = covered.filter { path in path.hasSuffix("/") }
        return files.filter { file in
            isData(file) && !covered.contains(file) && !folders.contains(where: file.hasPrefix)
        }
    }

    @Test(.enabled(if: Self.isRepository))
    internal func `REQ-LIC-6 every data file in git has a row in licenses DATA md`() throws {
        let listing = try ProcessCommandRunner().run([
            "git", "-C", Self.root.path, "-c", "core.quotePath=false", "ls-files",
        ])
        #expect(listing.status == 0, "\(listing.output)")
        let files = listing.output.split(separator: "\n").map(String.init)
        #expect(files.contains("App/Resources/dictionary.sqlite"))
        let map = try String(
            contentsOf: Self.root.appendingPathComponent(Self.mapPath), encoding: .utf8)
        let missing = Self.uncovered(files, map: map)
        #expect(missing.isEmpty, "no row in \(Self.mapPath) for \(missing)")
    }

    @Test
    internal func `REQ-LIC-6 a data file without a row is found`() {
        let map = """
            | Path | License |
            |---|---|
            | `data/overrides.jsonl` | CC BY-SA 4.0 |
            | `Packages/P/Tests/PTests/Fixtures/a.json` | Apache 2.0 |
            | `data/eval/results/` | CC BY-SA 4.0 |
            """
        let files = [
            "data/overrides.jsonl", "data/new.tsv", "data/raw/.gitkeep", "App/Resources/x.sqlite",
            "App/View.swift", "Packages/P/Tests/PTests/Fixtures/a.json",
            "Packages/P/Tests/PTests/Fixtures/b.gz", "Packages/P/Tests/PTests/ATests.swift",
            "Packages/P/Tests/.swiftlint.yml", "Packages/P/Sources/P/A.swift", "README.md",
            "data/eval/results/2026-12-19/report.md", "data/eval/resultsheet.tsv",
        ]
        #expect(
            Self.uncovered(files, map: map) == [
                "data/new.tsv", "App/Resources/x.sqlite", "Packages/P/Tests/PTests/Fixtures/b.gz",
                "data/eval/resultsheet.tsv",
            ])
    }
}
