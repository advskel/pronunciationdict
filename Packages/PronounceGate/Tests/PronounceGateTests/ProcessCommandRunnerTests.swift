import Testing

@testable import PronounceGate

/// Tests of the runner of real commands, on tools that every Mac has.
internal struct ProcessCommandRunnerTests {
    @Test
    internal func `D-58 a command's output and exit status are returned`() throws {
        let result = try ProcessCommandRunner().run(["echo", "one", "two"])
        #expect(result == CommandResult(output: "one two\n", status: 0))
    }

    @Test
    internal func `D-58 a failing or missing command has a status other than zero`() throws {
        #expect(try ProcessCommandRunner().run(["false"]).status == 1)
        #expect(try ProcessCommandRunner().run(["no-such-tool-for-pronounce-gate"]).status != 0)
    }
}
