internal import Foundation

/// The coverage check (REQ-DEV-6): a package's tests cover at least P-DEV-1 of its own lines.
internal enum CoverageChecker {
    /// Sums a coverage report over a package's own sources.
    ///
    /// The report also counts test files and a generated entry point. Only files under the
    /// package's `Sources` folder are the package's own.
    ///
    /// - Parameters:
    ///   - report: The report's JSON.
    ///   - packagePath: The package's folder.
    /// - Returns: The lines that can run and the lines the tests ran.
    /// - Throws: `DecodingError` if the JSON is not a coverage report.
    internal static func result(report: Data, packagePath: String) throws -> CoverageResult {
        let export = try JSONDecoder().decode(CoverageExport.self, from: report)
        let sources = realPath(packagePath) + "/Sources/"
        let own = export.data
            .flatMap(\.files)
            .filter { realPath($0.filename).hasPrefix(sources) }
            .map(\.summary.lines)
        return CoverageResult(
            covered: own.reduce(0) { $0 + $1.covered },
            lines: own.reduce(0) { $0 + $1.count }
        )
    }

    /// Resolves a path, so that two spellings of one place compare equal.
    ///
    /// - Parameter path: A path, relative or absolute.
    /// - Returns: The absolute path, with symbolic links resolved.
    private static func realPath(_ path: String) -> String {
        URL(fileURLWithPath: path).resolvingSymlinksInPath().path
    }
}
