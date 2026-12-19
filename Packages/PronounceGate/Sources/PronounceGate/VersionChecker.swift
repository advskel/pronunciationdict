/// The version check (REQ-DEV-10, D-58, D-283): the gate runs only with the tool versions that
/// `docs/spec/00-parameters.md` names.
internal struct VersionChecker {
    /// A tool whose version the gate checks.
    private struct Tool {
        /// The command that prints the tool's version.
        internal let command: [String]

        /// The version the tool must report, as `found` reads it.
        internal let expected: String

        /// The tool's name, with the ID of its parameter.
        internal let name: String

        /// Reads the version from what the command printed.
        internal let found: @Sendable (String) -> String
    }

    /// The tools to check: Xcode, which also brings swift-format (P-VER-5, P-VER-12); the `swift`
    /// on the search path, which must be the Swift of P-VER-5 (D-283); and SwiftLint (P-VER-9).
    private static let tools = [
        Tool(
            command: ["xcodebuild", "-version"],
            expected: "Xcode \(GateConstants.xcodeVersion)",
            name: "Xcode (P-VER-5)",
            found: firstLine(of:)
        ),
        Tool(
            command: ["swift", "--version"],
            expected: "Swift \(GateConstants.swiftVersion)",
            name: "swift (P-VER-5)",
            found: swiftVersion(in:)
        ),
        Tool(
            command: ["swiftlint", "version"],
            expected: GateConstants.swiftLintVersion,
            name: "SwiftLint (P-VER-9)",
            found: firstLine(of:)
        ),
    ]

    /// What runs the tools.
    internal let runner: any CommandRunner

    /// The first line of a tool's output.
    ///
    /// - Parameter output: What the tool printed.
    /// - Returns: The first line, or an empty text if it printed nothing.
    private static func firstLine(of output: String) -> String {
        output.split(separator: "\n").first.map(String.init) ?? ""
    }

    /// The Swift version in what `swift --version` printed, such as "Swift 6.4" from
    /// "swift-driver version: 1.168.6 Apple Swift version 6.4.4 (swiftlang-6.4.4.3.6 …)": P-VER-5
    /// names a major and a minor number, so the patch number is left out (D-283).
    ///
    /// - Parameter output: What `swift --version` printed.
    /// - Returns: "Swift" and the major and minor numbers, or the first line of the output if it
    ///   names no Swift version.
    private static func swiftVersion(in output: String) -> String {
        guard let match = output.firstMatch(of: #/Swift version (\d+)\.(\d+)/#) else {
            return firstLine(of: output)
        }
        return "Swift \(match.1).\(match.2)"
    }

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
        let found = tool.found(result.output)
        if found == tool.expected {
            return nil
        }
        return "error: \(tool.name) is \"\(found)\", but \(advice)"
    }
}
