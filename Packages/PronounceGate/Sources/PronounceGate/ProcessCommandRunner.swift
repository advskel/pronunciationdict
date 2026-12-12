internal import Foundation

/// Runs real commands, found through the search path.
internal struct ProcessCommandRunner: CommandRunner {
    /// The tool that finds a command in the search path and runs it.
    private static let launcher = "/usr/bin/env"

    /// Runs a command and waits for it to end.
    ///
    /// - Parameter command: The tool's name and its arguments.
    /// - Returns: What the command printed, and its exit status.
    /// - Throws: An error if the command cannot be started.
    internal func run(_ command: [String]) throws -> CommandResult {
        let process = Process()
        let pipe = Pipe()
        process.executableURL = URL(fileURLWithPath: Self.launcher)
        process.arguments = command
        process.standardOutput = pipe
        process.standardError = pipe
        try process.run()
        let output = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        return CommandResult(
            output: String(bytes: output, encoding: .utf8) ?? "",
            status: process.terminationStatus
        )
    }
}
