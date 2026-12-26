import Foundation

/// A direct call of `claude -p`: signed in with the owner's plan, without tools, and without any
/// file of the project (REQ-GEN-12, D-502).
internal struct ClaudeCall: Sendable {
    /// The program: `claude`, found on the path, or a stand-in's path in the tests.
    internal let program: String

    /// An empty folder the call runs in, so that it reads none of the project's files.
    internal let folder: URL

    /// The arguments of a call; the names are never among them.
    ///
    /// - Parameters:
    ///   - list: The list, which says the model and the effort.
    ///   - instructions: The instructions, as the system prompt.
    /// - Returns: The arguments after the program's name.
    internal static func arguments(for list: DirectList, instructions: String) -> [String] {
        [
            "-p", "--model", list.model, "--effort", list.effort, "--safe-mode",
            "--strict-mcp-config", "--tools", "", "--no-session-persistence", "--output-format",
            "stream-json", "--verbose", "--system-prompt", instructions,
        ]
    }

    /// Asks some lines, which reach the model on the standard input, as data.
    ///
    /// - Parameters:
    ///   - lines: The lines.
    ///   - list: Their list.
    ///   - instructions: The instructions.
    /// - Returns: The reply; an incomplete one when the call failed.
    /// - Throws: `PipelineError.writeFailed` when the call cannot be started.
    internal func ask(_ lines: [String], of list: DirectList, instructions: String)
        async throws(PipelineError) -> DirectReply
    {
        // Files, not pipes, so that a long answer never waits for its reader.
        let name = UUID().uuidString
        let input = folder.appendingPathComponent("\(name).in")
        let output = folder.appendingPathComponent("\(name).out")
        defer {
            for file in [input, output] {
                try? FileManager.default.removeItem(at: file)
            }
        }
        try SafeFile.write(Data(lines.map { $0 + "\n" }.joined().utf8), to: input)
        try SafeFile.write(Data(), to: output)
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/env")
        process.arguments = [program] + Self.arguments(for: list, instructions: instructions)
        process.currentDirectoryURL = folder
        process.environment = ProcessInfo.processInfo.environment.merging(
            ["CLAUDE_CODE_MAX_OUTPUT_TOKENS": PipelineConstants.directOutputTokens]
        ) { _, new in new }
        do {
            process.standardInput = try FileHandle(forReadingFrom: input)
            process.standardOutput = try FileHandle(forWritingTo: output)
            process.standardError = FileHandle.nullDevice
            try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, Error>) in
                process.terminationHandler = { _ in done.resume() }
                do {
                    try process.run()
                } catch {
                    process.terminationHandler = nil
                    done.resume(throwing: error)
                }
            }
        } catch {
            throw .writeFailed(path: program, reason: error.localizedDescription)
        }
        let data = FileManager.default.contents(atPath: output.path) ?? Data()
        return DirectReply(output: String(bytes: data, encoding: .utf8) ?? "")
    }
}
