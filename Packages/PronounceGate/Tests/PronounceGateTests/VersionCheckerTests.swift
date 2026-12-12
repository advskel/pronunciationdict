import Testing

@testable import PronounceGate

/// Tests of the version check (REQ-DEV-10, D-58).
internal struct VersionCheckerTests {
    /// What the check says of a wrong or missing tool.
    private static let advice = "docs/spec/00-parameters.md names"

    @Test
    internal func `D-58 the versions of 00-parameters pass`() {
        #expect(VersionChecker(runner: StubCommandRunner.matching).mismatches().isEmpty)
    }

    @Test
    internal func `P-VER-5 another Xcode is a mismatch`() {
        let runner = StubCommandRunner(
            xcode: "Xcode 27.3\nBuild version 27C1\n", swiftLint: "0.65.1\n")
        let expected =
            "error: Xcode (P-VER-5) is \"Xcode 27.3\", but \(Self.advice) \"Xcode 27.2\" (D-58)"
        #expect(VersionChecker(runner: runner).mismatches() == [expected])
    }

    @Test
    internal func `P-VER-9 another SwiftLint is a mismatch`() {
        let runner = StubCommandRunner(xcode: "Xcode 27.2\n", swiftLint: "0.65.10\n")
        let expected =
            "error: SwiftLint (P-VER-9) is \"0.65.10\", but \(Self.advice) \"0.65.1\" (D-58)"
        #expect(VersionChecker(runner: runner).mismatches() == [expected])
    }

    @Test
    internal func `D-58 a tool that is missing, fails, or prints nothing is a mismatch`() {
        let missing = StubCommandRunner(results: [
            "xcodebuild": CommandResult(output: "Xcode 27.2\n", status: 1)
        ])
        let silent = StubCommandRunner(xcode: "", swiftLint: "0.65.1\n")
        #expect(
            VersionChecker(runner: missing).mismatches() == [
                "error: Xcode (P-VER-5) did not run; \(Self.advice) \"Xcode 27.2\" (D-58)",
                "error: SwiftLint (P-VER-9) did not run; \(Self.advice) \"0.65.1\" (D-58)",
            ]
        )
        #expect(
            VersionChecker(runner: silent).mismatches() == [
                "error: Xcode (P-VER-5) is \"\", but \(Self.advice) \"Xcode 27.2\" (D-58)"
            ]
        )
    }
}
