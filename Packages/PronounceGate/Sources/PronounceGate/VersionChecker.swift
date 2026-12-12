/// The version check (REQ-DEV-10, D-58): the gate runs only with the tool versions that
/// `docs/spec/00-parameters.md` names.
internal struct VersionChecker {
    /// A tool whose version the gate checks.
    private struct Tool {
        /// The command that prints the tool's version.
        internal let command: [String]

        /// The first line the command must print.
        internal let expected: String

        /// The tool's name, with the ID of its parameter.
        internal let name: String
    }

    /// The tools to check: Xcode, which also brings Swift and swift-format (P-VER-5, P-VER-12),
    /// and SwiftLint (P-VER-9).
    private static let tools = [
        Tool(
            command: ["xcodebuild", "-version"],
            expected: "Xcode \(GateConstants.xcodeVersion)",
            name: "Xcode (P-VER-5)"
        ),
        Tool(
            command: ["swiftlint", "version"],
            expected: GateConstants.swiftLintVersion,
            name: "SwiftLint (P-VER-9)"
        ),
    ]

    /// What runs the tools.
    internal let runner: any CommandRunner

    /// Checks every tool's version.
    ///
    /// - Returns: One line for each tool that is missing or is another version. Empty if all match.
    internal func mismatches() -> [String] {
        Self.tools.compactMap { mismatch(of: $0) }
    }

    /// Checks one tool's version.
    ///
    /// - Parameter tool: The tool.
    /// - Returns: A line that says what is wrong, or `nil` if the version matches.
    private func mismatch(of tool: Tool) -> String? {
        let advice = "docs/spec/00-parameters.md names \"\(tool.expected)\" (D-58)"
        guard let result = try? runner.run(tool.command), result.status == 0 else {
            return "error: \(tool.name) did not run; \(advice)"
        }
        let found = result.output.split(separator: "\n").first.map(String.init) ?? ""
        if found == tool.expected {
            return nil
        }
        return "error: \(tool.name) is \"\(found)\", but \(advice)"
    }
}
