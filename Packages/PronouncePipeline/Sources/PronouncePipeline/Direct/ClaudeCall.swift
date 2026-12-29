import Foundation

/// A direct call of `claude -p`: signed in with the owner's plan, without tools, and without any
/// file of the project (REQ-GEN-12, D-502).
internal struct ClaudeCall: Sendable {
    /// What begins the names of the variables that choose an account, a server, or a model.
    private static let withheldPrefixes = ["ANTHROPIC_", "CLAUDE_CODE_USE_"]

    /// The program: `claude`, found on the path, or a stand-in's path in the tests.
    internal let program: String

    /// An empty folder the call runs in, so that it reads none of the project's files.
    internal let folder: URL

    /// What may end the call early.
    internal let stop: DirectStop

    /// Waits for the time limit, and for a call told to end; the tests' stand-in does not wait.
    internal var wait: @Sendable (Duration) async throws -> Void = { try await Task.sleep(for: $0) }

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

    /// The environment of a call: without what would choose another account than the owner's plan,
    /// another server, or another model (REQ-GEN-12, D-35).
    ///
    /// - Parameter own: This program's environment.
    /// - Returns: The rest of it, with the most tokens a call may write.
    internal static func environment(from own: [String: String]) -> [String: String] {
        var environment = own.filter { name, _ in
            !withheldPrefixes.contains(where: name.hasPrefix)
        }
        environment["CLAUDE_CODE_MAX_OUTPUT_TOKENS"] = PipelineConstants.directOutputTokens
        return environment
    }

    /// The text of a file.
    ///
    /// - Parameter file: The file.
    /// - Returns: Its text; empty when it cannot be read, which counts as no answer.
    private static func text(of file: URL) -> String {
        FileManager.default.contents(atPath: file.path)
            .flatMap { String(bytes: $0, encoding: .utf8) } ?? ""
    }

    /// How a program ended by itself, with what it said went wrong: in its result, or else in the
    /// last line of its error output.
    ///
    /// - Parameters:
    ///   - process: The program.
    ///   - said: What its result says, if it does.
    ///   - errors: Its error output.
    /// - Returns: Such as `exit status 3, "not signed in"`.
    private static func reason(_ process: Process, said: String?, errors: String) -> String {
        let end = process.terminationReason == .exit ? "exit status" : "signal"
        let last = (said ?? errors).split(whereSeparator: \.isNewline)
            .last { !$0.allSatisfy(\.isWhitespace) }
        return "\(end) \(process.terminationStatus), "
            + (last.map { "\"\($0)\"" } ?? "no error output")
    }

    /// Asks some lines, which reach the model on the standard input, as data.
    ///
    /// - Parameters:
    ///   - lines: The lines.
    ///   - list: Their list.
    ///   - instructions: The instructions.
    /// - Returns: The reply; an incomplete one, with the reason, when the call failed.
    /// - Throws: `PipelineError.writeFailed` when the call cannot be started.
    internal func ask(_ lines: [String], of list: DirectList, instructions: String)
        async throws(PipelineError) -> DirectReply
    {
        // Files, not pipes, so that a long answer never waits for its reader.
        let name = UUID().uuidString
        let input = folder.appendingPathComponent("\(name).in")
        let output = folder.appendingPathComponent("\(name).out")
        let errors = folder.appendingPathComponent("\(name).err")
        defer {
            for file in [input, output, errors] {
                try? FileManager.default.removeItem(at: file)
            }
        }
        try SafeFile.write(Data(lines.map { $0 + "\n" }.joined().utf8), to: input)
        try SafeFile.write(Data(), to: output)
        try SafeFile.write(Data(), to: errors)
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/env")
        process.arguments = [program] + Self.arguments(for: list, instructions: instructions)
        process.currentDirectoryURL = folder
        process.environment = Self.environment(from: ProcessInfo.processInfo.environment)
        let isLate: Bool
        do {
            process.standardInput = try FileHandle(forReadingFrom: input)
            process.standardOutput = try FileHandle(forWritingTo: output)
            process.standardError = try FileHandle(forWritingTo: errors)
            isLate = try await run(process)
        } catch {
            throw .writeFailed(path: program, reason: error.localizedDescription)
        }
        var reply = DirectReply(output: Self.text(of: output))
        if !reply.isComplete {
            if isLate {
                reply.failure = "ended after \(PipelineConstants.directCallSeconds) seconds"
            } else if stop.isEnding {
                reply.failure = "ended by the second signal"
            } else {
                reply.failure = Self.reason(
                    process, said: reply.failure, errors: Self.text(of: errors))
            }
        }
        return reply
    }

    /// Runs a program until it ends, is told to end, or takes longer than P-GEN-13's limit.
    ///
    /// - Parameter process: The program.
    /// - Returns: Whether it took too long.
    /// - Throws: An error when the program cannot be started.
    private func run(_ process: Process) async throws -> Bool {
        let (ended, end) = AsyncStream<Void>.makeStream()
        process.terminationHandler = { _ in end.finish() }
        try process.run()
        let call = UUID()
        stop.add(call) { self.end(process) }
        defer { stop.remove(call) }
        let limit = Task {
            do {
                try await wait(.seconds(PipelineConstants.directCallSeconds))
            } catch {
                // The call ended first.
                return false
            }
            self.end(process)
            return true
        }
        for await _ in ended {
            // Nothing is sent: the stream only ends.
        }
        limit.cancel()
        return await limit.value
    }

    /// Ends a program: asks it to, and stops it by force when it has not ended soon after.
    ///
    /// - Parameter process: The program, which has been started.
    private func end(_ process: Process) {
        process.terminate()
        Task {
            try? await wait(.seconds(PipelineConstants.directEndSeconds))
            if process.isRunning {
                kill(process.processIdentifier, SIGKILL)
            }
        }
    }
}
