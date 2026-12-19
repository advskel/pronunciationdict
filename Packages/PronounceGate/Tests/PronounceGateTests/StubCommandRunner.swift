@testable import PronounceGate

/// A stand-in for the real tools: it answers each command from a table.
internal struct StubCommandRunner: CommandRunner {
    /// What a tool that is not in the table does.
    internal struct MissingTool: Error {}

    /// What `swift --version` prints for the Swift of `00-parameters.md` (P-VER-5).
    internal static let matchingSwift =
        "swift-driver version: 1.168.6 Apple Swift version 6.4.4 (swiftlang-6.4.4.3.6 "
        + "clang-2100.5.3.3)\nTarget: arm64-apple-macosx27.2.0\n"

    /// A runner where every tool prints the version of `00-parameters.md`.
    internal static var matching: Self {
        Self(xcode: "Xcode 27.3\nBuild version 27C47\n", swiftLint: "0.65.1\n")
    }

    /// The result for each tool, by the tool's name.
    internal let results: [String: CommandResult]

    /// Makes a runner where every tool runs, Xcode and SwiftLint printing some text and `swift` the
    /// version of `00-parameters.md`.
    ///
    /// - Parameters:
    ///   - xcode: What `xcodebuild -version` prints.
    ///   - swiftLint: What `swiftlint version` prints.
    internal init(xcode: String, swiftLint: String) {
        self.init(xcode: xcode, swiftLint: swiftLint, swift: Self.matchingSwift)
    }

    /// Makes a runner where every tool runs and prints some text.
    ///
    /// - Parameters:
    ///   - xcode: What `xcodebuild -version` prints.
    ///   - swiftLint: What `swiftlint version` prints.
    ///   - swift: What `swift --version` prints.
    internal init(xcode: String, swiftLint: String, swift: String) {
        self.init(results: [
            "swift": CommandResult(output: swift, status: 0),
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
