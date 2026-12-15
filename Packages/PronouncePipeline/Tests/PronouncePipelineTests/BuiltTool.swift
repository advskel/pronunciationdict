import Foundation

/// The built `pronounce-pipeline`, run as a process of its own.
///
/// A second process has another hash seed, so an order taken from a Dictionary or a Set shows
/// there and not in two runs inside the test's own process (REQ-PIPE-2, R1-45). It also shows a
/// command's exit status (REQ-PIPE-3).
internal enum BuiltTool {
    /// The tool's name among the build's products.
    private static let name = "pronounce-pipeline"

    /// The variable that says where a process built for coverage writes its counts.
    private static let profileVariable = "LLVM_PROFILE_FILE"

    /// The tool's file, or nil when the test's own binary cannot be found.
    ///
    /// `swift test` builds the tool beside the test bundle, whose binary is
    /// `<products>/<bundle>.xctest/Contents/MacOS/<bundle>`.
    internal static var url: URL? {
        var info = Dl_info()
        guard dladdr(#dsohandle, &info) != 0, let path = info.dli_fname else {
            return nil
        }
        return URL(fileURLWithPath: String(cString: path))
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent(name)
    }

    /// Runs the tool and waits for it to end.
    ///
    /// - Parameters:
    ///   - arguments: The arguments after the tool's name.
    ///   - folder: The folder to run it in. A tool built for coverage writes its counts there,
    ///     not among the test run's own.
    /// - Returns: The exit status, and what the tool printed to either stream.
    /// - Throws: An error when the tool is not found or cannot be started.
    internal static func run(_ arguments: [String], in folder: URL) throws
        -> (status: Int32, output: String)
    {
        guard let tool = url, FileManager.default.isExecutableFile(atPath: tool.path) else {
            throw CocoaError(.fileNoSuchFile)
        }
        let process = Process()
        process.executableURL = tool
        process.arguments = arguments
        process.currentDirectoryURL = folder
        var environment = ProcessInfo.processInfo.environment
        environment[profileVariable] = folder.appendingPathComponent("tool-%p.profraw").path
        process.environment = environment
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = pipe
        try process.run()
        let printed = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        return (process.terminationStatus, String(data: printed, encoding: .utf8) ?? "")
    }
}
