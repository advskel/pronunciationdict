@testable import PronounceGate

/// A stand-in for the real tools: it answers each command from a table.
internal struct StubCommandRunner: CommandRunner {
    /// What a tool that is not in the table does.
    internal struct MissingTool: Error {}

    /// A runner where both tools print the versions of `00-parameters.md`.
    internal static var matching: Self {
        Self(xcode: "Xcode 27.2\nBuild version 27B52\n", swiftLint: "0.65.1\n")
    }

    /// The result for each tool, by the tool's name.
    internal let results: [String: CommandResult]

    /// Makes a runner where both tools run and print some text.
    ///
    /// - Parameters:
    ///   - xcode: What `xcodebuild -version` prints.
    ///   - swiftLint: What `swiftlint version` prints.
    internal init(xcode: String, swiftLint: String) {
        self.init(results: [
            "swiftlint": CommandResult(output: swiftLint, status: 0),
            "xcodebuild": CommandResult(output: xcode, status: 0),
        ])
    }

    /// Makes a runner from a table.
    ///
    /// - Parameter results: The result for each tool, by the tool's name.
    internal init(results: [String: CommandResult]) {
        self.results = results
    }

    /// Answers a command from the table.
    ///
    /// - Parameter command: The tool's name and its arguments.
    /// - Returns: The tool's result in the table.
    /// - Throws: `MissingTool` if the tool is not in the table.
    internal func run(_ command: [String]) throws -> CommandResult {
        guard let name = command.first, let result = results[name] else {
            throw MissingTool()
        }
        return result
    }
}
