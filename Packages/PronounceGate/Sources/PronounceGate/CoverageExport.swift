/// The part of a coverage report that the coverage check reads.
///
/// The report is the JSON that `swift test --enable-code-coverage` writes, in the format
/// `llvm.coverage.json.export`.
internal struct CoverageExport: Decodable {
    /// One source file's coverage.
    internal struct File: Decodable {
        /// The file's absolute path.
        internal let filename: String

        /// The file's totals.
        internal let summary: Summary
    }

    /// A count of lines.
    internal struct Lines: Decodable {
        /// How many lines can run.
        internal let count: Int

        /// How many of them the tests ran.
        internal let covered: Int
    }

    /// One test run's coverage.
    internal struct Run: Decodable {
        /// Every file the run compiled, test files included.
        internal let files: [File]
    }

    /// One file's totals.
    internal struct Summary: Decodable {
        /// The file's lines.
        internal let lines: Lines
    }

    /// The runs in the report, of which SwiftPM writes one.
    internal let data: [Run]
}
