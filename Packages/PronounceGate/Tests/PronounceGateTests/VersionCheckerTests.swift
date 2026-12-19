import Testing

@testable import PronounceGate

/// Tests of the version check (REQ-DEV-10, D-58, D-283).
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
            xcode: "Xcode 27.4\nBuild version 27D1\n", swiftLint: "0.65.1\n")
        let expected =
            "error: Xcode (P-VER-5) is \"Xcode 27.4\", but \(Self.advice) \"Xcode 27.3\" (D-58)"
        #expect(VersionChecker(runner: runner).mismatches() == [expected])
    }

    @Test
    internal func `D-283 another Swift on the path is a mismatch`() {
        let runner = StubCommandRunner(
            xcode: "Xcode 27.3\n",
            swiftLint: "0.65.1\n",
            swift: "swift-driver version: 1.170.2 Apple Swift version 6.5 (swiftlang-6.5.0.1.2)\n")
        let expected =
            "error: swift (P-VER-5) is \"Swift 6.5\", but \(Self.advice) \"Swift 6.4\" (D-58)"
        #expect(VersionChecker(runner: runner).mismatches() == [expected])
    }

    @Test
    internal func `D-283 a Swift whose patch number differs, or a toolchain's, still matches`() {
        let patch = "Apple Swift version 6.4 (swiftlang-6.4.0.1.1 clang-2100.0.1.1)\n"
        let toolchain = "Swift version 6.4.5 (swift-6.4.5-RELEASE)\nTarget: arm64-apple-macosx\n"
        for output in [patch, toolchain] {
            let runner = StubCommandRunner(
                xcode: "Xcode 27.3\n", swiftLint: "0.65.1\n", swift: output)
            #expect(VersionChecker(runner: runner).mismatches().isEmpty, "\(output)")
        }
    }

    @Test
    internal func `D-283 a swift that names no version is a mismatch by its first line`() {
        let runner = StubCommandRunner(
            xcode: "Xcode 27.3\n", swiftLint: "0.65.1\n", swift: "something else\nmore\n")
        let expected =
            "error: swift (P-VER-5) is \"something else\", but \(Self.advice) \"Swift 6.4\" (D-58)"
        #expect(VersionChecker(runner: runner).mismatches() == [expected])
    }

    @Test
    internal func `P-VER-9 another SwiftLint is a mismatch`() {
        let runner = StubCommandRunner(xcode: "Xcode 27.3\n", swiftLint: "0.65.10\n")
        let expected =
            "error: SwiftLint (P-VER-9) is \"0.65.10\", but \(Self.advice) \"0.65.1\" (D-58)"
        #expect(VersionChecker(runner: runner).mismatches() == [expected])
    }

    @Test
    internal func `D-58 a tool that is missing, fails, or prints nothing is a mismatch`() {
        let missing = StubCommandRunner(results: [
            "xcodebuild": CommandResult(output: "Xcode 27.3\n", status: 1)
        ])
        let silent = StubCommandRunner(xcode: "", swiftLint: "0.65.1\n")
        #expect(
            VersionChecker(runner: missing).mismatches() == [
                "error: Xcode (P-VER-5) did not run; \(Self.advice) \"Xcode 27.3\" (D-58)",
                "error: swift (P-VER-5) did not run; \(Self.advice) \"Swift 6.4\" (D-58)",
                "error: SwiftLint (P-VER-9) did not run; \(Self.advice) \"0.65.1\" (D-58)",
            ]
        )
        #expect(
            VersionChecker(runner: silent).mismatches() == [
                "error: Xcode (P-VER-5) is \"\", but \(Self.advice) \"Xcode 27.3\" (D-58)"
            ]
        )
    }
}
