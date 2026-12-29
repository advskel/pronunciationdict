import Foundation
import Synchronization
import Testing

@testable import PronouncePipeline

/// Tests of the direct call itself, against a stand-in for `claude` (REQ-GEN-12, D-501, D-502).
internal struct ClaudeCallTests {
    /// The stand-in's script.
    ///
    /// - Parameter root: The folder it writes to.
    /// - Returns: The script.
    private static func script(_ root: TemporaryRoot) -> String {
        """
        #!/bin/sh
        printf '%s\\n' "$@" > "\(root.url.path)/arguments"
        cat > "\(root.url.path)/input"
        cat "\(root.url.path)/reply"
        """
    }

    /// A stand-in that keeps its arguments and input, and answers with what `reply` holds.
    ///
    /// - Parameters:
    ///   - root: A folder.
    ///   - reply: What it prints.
    /// - Returns: The call.
    /// - Throws: An error when a file cannot be written.
    private static func standIn(in root: TemporaryRoot, printing reply: String) throws -> ClaudeCall
    {
        try root.write(Data(reply.utf8), to: "reply")
        return try standIn(in: root, script: script(root))
    }

    /// A stand-in that runs a script.
    ///
    /// - Parameters:
    ///   - root: A folder.
    ///   - script: The script.
    ///   - stop: What may end the call.
    /// - Returns: The call.
    /// - Throws: An error when a file cannot be written.
    private static func standIn(
        in root: TemporaryRoot, script: String, stop: DirectStop = DirectStop()
    ) throws -> ClaudeCall {
        try root.write(Data(script.utf8), to: "claude")
        let program = root.url.appendingPathComponent("claude").path
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: program)
        let folder = root.url.appendingPathComponent("empty")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return ClaudeCall(program: program, folder: folder, stop: stop)
    }

    @Test(arguments: [
        (DirectList.missingNames, "claude-sonnet-5-6", "low"),
        (DirectList.knownPeople, "claude-opus-5-6", "medium"),
    ])
    internal func `D-501 each list has its model and effort, and no tools`(
        list: DirectList, model: String, effort: String
    ) {
        let arguments = ClaudeCall.arguments(for: list, instructions: "Say it.")
        for (option, value) in [("--model", model), ("--effort", effort), ("--tools", "")] {
            let place = arguments.firstIndex(of: option)
            #expect(place.map { arguments[$0 + 1] } == value)
        }
        #expect(arguments.contains("--safe-mode"))
        #expect(arguments.last == "Say it.")
    }

    @Test
    internal func `REQ-GEN-12 names reach the call as data, never as part of a command`()
        async throws
    {
        let root = try TemporaryRoot()
        let events = [
            #"{"type":"system","subtype":"init"}"#,
            #"{"type":"rate_limit_event","rate_limit_info":{"status":"allowed_warning","#
                + #""rateLimitType":"seven_day","utilization":0.42}}"#,
            #"{"type":"result","is_error":false,"result":"```\nD'Arc|ˈdɑɹk|||\n\n```"}"#,
        ]
        let call = try Self.standIn(in: root, printing: events.joined(separator: "\n"))
        let lines = [#"D'Arc"; touch "$HOME/x"; echo ' | France"#, "$(id)"]
        let reply = try await call.ask(lines, of: .missingNames, instructions: "Say it.")
        #expect(reply.lines == ["D'Arc|ˈdɑɹk|||"])
        #expect(reply.usedShare == 0.42)
        #expect(reply.isComplete)
        let input = root.url.appendingPathComponent("input")
        let arguments = root.url.appendingPathComponent("arguments")
        #expect(
            try String(contentsOf: input, encoding: .utf8) == lines.joined(separator: "\n") + "\n")
        #expect(try !String(contentsOf: arguments, encoding: .utf8).contains("D'Arc"))
        #expect(try FileManager.default.contentsOfDirectory(atPath: call.folder.path).isEmpty)
    }

    @Test
    internal func `REQ-GEN-12 a reply that is refused, broken, or empty is not complete`() {
        let refused = DirectReply(
            output: #"{"type":"rate_limit_event","rate_limit_info":{"status":"rejected","#
                + #""unifiedWindows":{"seven_day":{"utilization":1.0}}}}"#
                + "\n" + #"{"type":"result","is_error":true,"result":"limit"}"#)
        #expect(refused.isAtLimit)
        #expect(refused.usedShare == 1)
        #expect(!refused.isComplete)
        #expect(!DirectReply(output: "").isComplete)
        #expect(!DirectReply(output: "not JSON").isComplete)
    }

    @Test
    internal func `REQ-GEN-12 a call gets nothing that chooses an account, a server, or a model`() {
        let own = [
            "ANTHROPIC_API_KEY": "key", "ANTHROPIC_BASE_URL": "url", "ANTHROPIC_MODEL": "model",
            "CLAUDE_CODE_USE_BEDROCK": "1", "CLAUDE_CODE_USE_VERTEX": "1", "PATH": "/bin",
            "HOME": "/home", "CLAUDE_CODE_OAUTH_TOKEN": "own", "MY_ANTHROPIC_NOTE": "note",
            "CLAUDE_CODE_MAX_OUTPUT_TOKENS": "1",
        ]
        #expect(
            ClaudeCall.environment(from: own) == [
                "PATH": "/bin", "HOME": "/home", "CLAUDE_CODE_OAUTH_TOKEN": "own",
                "MY_ANTHROPIC_NOTE": "note",
                "CLAUDE_CODE_MAX_OUTPUT_TOKENS": PipelineConstants.directOutputTokens,
            ])
    }

    @Test(arguments: [
        (
            "echo first >&2; echo 'not signed in' >&2; echo >&2; exit 3",
            #"exit status 3, "not signed in""#
        ),
        ("exit 0", "exit status 0, no error output"),
        ("kill -KILL $$", "signal 9, no error output"),
        (
            #"echo '{"type":"result","is_error":true,"result":"Please log in"}'; exit 1"#,
            #"exit status 1, "Please log in""#
        ),
    ])
    internal func `REQ-GEN-12 a failed call says its exit status and what went wrong`(
        script: String, reason: String
    ) async throws {
        let root = try TemporaryRoot()
        let call = try Self.standIn(in: root, script: "#!/bin/sh\n\(script)\n")
        let reply = try await call.ask(["Balgyn"], of: .missingNames, instructions: "Say it.")
        #expect(!reply.isComplete)
        #expect(reply.failure == reason)
        #expect(try FileManager.default.contentsOfDirectory(atPath: call.folder.path).isEmpty)
    }

    @Test(.timeLimit(.minutes(1)))
    internal func `P-GEN-13 a call that takes longer than 15 minutes is ended and failed`()
        async throws
    {
        let root = try TemporaryRoot()
        // It does not end when asked to, so only force ends it.
        let started = root.url.appendingPathComponent("started").path
        var call = try Self.standIn(
            in: root, script: "#!/bin/sh\ntrap '' TERM\n: > '\(started)'\nexec sleep 600\n")
        let waits = Mutex<[Duration]>([])
        call.wait = { duration in
            waits.withLock { $0.append(duration) }
            while !FileManager.default.fileExists(atPath: started) {
                await Task.yield()
            }
        }
        let reply = try await call.ask(["Balgyn"], of: .missingNames, instructions: "Say it.")
        #expect(waits.withLock(\.self) == [.seconds(15 * 60), .seconds(10)])
        #expect(!reply.isComplete)
        #expect(reply.failure == "ended after 900 seconds")
    }

    @Test(.timeLimit(.minutes(1)))
    internal func `REQ-GEN-12 the second signal ends a call under way, and no other begins`()
        async throws
    {
        let root = try TemporaryRoot()
        let stop = DirectStop()
        let started = root.url.appendingPathComponent("started").path
        let call = try Self.standIn(
            in: root, script: "#!/bin/sh\n: > '\(started)'\nexec sleep 600\n", stop: stop)
        async let first = call.ask(["Balgyn"], of: .missingNames, instructions: "Say it.")
        while !FileManager.default.fileExists(atPath: started) {
            await Task.yield()
        }
        #expect(stop.interrupt().contains("1 calls"))
        #expect(!stop.isEnding)
        _ = stop.interrupt()
        #expect(try await first.failure == "ended by the second signal")
        let next = try await call.ask(["Balgyn"], of: .missingNames, instructions: "Say it.")
        #expect(next.failure == "ended by the second signal")
    }

    @Test
    internal func `P-GEN-13 a list gives each name once, with its hint`() {
        let list = DirectQuestion.list("Balgyn\tKazakhstan\n\nBalgyn\tRussia\nA|b\t\nOkoro\n")
        #expect(list.map(\.text) == ["Balgyn | Kazakhstan", "Okoro"])
    }

    @Test
    internal func `P-GEN-13 a hidden name has its hint and its sounds`() {
        let names = HiddenName.list("Yevgeny\tRussia\tjɛvˈɡeɪni, jɛvˈɡɛni\nbroken\n")
        #expect(names.map(\.question.text) == ["Yevgeny | Russia"])
        #expect(
            names.first?.isClose(ShortAnswer.read("Yevgeny|jɛvˈɡɛni|ru||", for: "Yevgeny")) == true)
        #expect(names.first?.isClose(.noName) == false)
    }
}
