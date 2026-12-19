internal import Foundation

/// The command-line tool `pronounce-gate` (D-57): the checks of the gate that no other tool does.
internal struct GateCommand {
    /// How many arguments `coverage` takes: the report and the package's folder.
    private static let coverageArgumentCount = 2

    /// How to call the tool.
    private static let usage = [
        "usage: pronounce-gate docs <file or folder>...",
        "       pronounce-gate coverage <coverage report> <package folder>",
        "       pronounce-gate versions",
    ]

    /// What runs other tools.
    internal let runner: any CommandRunner

    /// Runs one command.
    ///
    /// - Parameter arguments: The command's name and its arguments.
    /// - Returns: The lines to print and the exit status.
    internal func run(arguments: [String]) -> GateOutcome {
        let rest = Array(arguments.dropFirst())
        do {
            switch (arguments.first, rest.count) {
            case ("docs", 1...):
                return try docs(paths: rest)

            case ("coverage", Self.coverageArgumentCount):
                return try coverage(reportPath: rest[0], packagePath: rest[1])

            case ("versions", 0):
                return versions()

            default:
                return GateOutcome(lines: Self.usage, status: GateOutcome.unusable)
            }
        } catch {
            return GateOutcome(lines: [error.text], status: GateOutcome.unusable)
        }
    }

    /// Checks the doc comments of every Swift file at or under some paths (REQ-DEV-4).
    ///
    /// - Parameter paths: Files and folders.
    /// - Returns: One line for each finding, then a count.
    /// - Throws: `GateError` if a path does not exist or a file cannot be read.
    private func docs(paths: [String]) throws(GateError) -> GateOutcome {
        let files = try SourceFiles.swiftFiles(under: paths)
        var findings: [Finding] = []
        for file in files {
            guard let source = try? String(contentsOfFile: file, encoding: .utf8) else {
                throw GateError.unreadable(file)
            }
            findings += DocCommentChecker.findings(in: source, path: file)
        }
        let count = "docs: \(findings.count) findings in \(files.count) files (REQ-DEV-4)"
        return GateOutcome(
            lines: findings.map(\.text) + [count],
            status: findings.isEmpty ? GateOutcome.passed : GateOutcome.failed
        )
    }

    /// Checks a package's line coverage against the floor (REQ-DEV-6, P-DEV-1).
    ///
    /// - Parameters:
    ///   - reportPath: The coverage report that `swift test` wrote.
    ///   - packagePath: The package's folder.
    /// - Returns: One line with the coverage and the verdict.
    /// - Throws: `GateError.unreadable` if the report cannot be read.
    private func coverage(reportPath: String, packagePath: String) throws(GateError) -> GateOutcome
    {
        guard
            let report = FileManager.default.contents(atPath: reportPath),
            let result = try? CoverageChecker.result(report: report, packagePath: packagePath)
        else {
            throw GateError.unreadable(reportPath)
        }
        return GateOutcome(
            lines: [result.text],
            status: result.meetsFloor ? GateOutcome.passed : GateOutcome.failed
        )
    }

    /// Checks the versions of the tools the gate runs with (D-58, D-283).
    ///
    /// - Returns: One line for each wrong version, or one line that says all match.
    private func versions() -> GateOutcome {
        let mismatches = VersionChecker(runner: runner).mismatches()
        if mismatches.isEmpty {
            let lines = [
                "versions: ok (Xcode, swift, and SwiftLint are the versions of 00-parameters.md)"
            ]
            return GateOutcome(lines: lines, status: GateOutcome.passed)
        }
        return GateOutcome(lines: mismatches, status: GateOutcome.failed)
    }
}
