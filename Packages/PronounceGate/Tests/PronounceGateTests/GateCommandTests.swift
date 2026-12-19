import Foundation
import Testing

@testable import PronounceGate

/// Tests of `pronounce-gate` as it is called from the command line.
internal struct GateCommandTests {
    /// The tool, with stand-ins for Xcode, swift, and SwiftLint that print the right versions.
    private let command = GateCommand(runner: StubCommandRunner.matching)

    @Test(arguments: [
        [], ["docs"], ["coverage", "one"], ["coverage", "1", "2", "3"], ["versions", "x"],
        ["other"],
    ])
    internal func `D-57 a wrong call prints the usage and exits with 2`(arguments: [String]) {
        let outcome = command.run(arguments: arguments)
        #expect(outcome.status == 2)
        #expect(outcome.lines.first == "usage: pronounce-gate docs <file or folder>...")
    }

    @Test
    internal func `REQ-DEV-4 docs prints each finding and exits with 1`() throws {
        let folder = try TemporaryFolder()
        defer { folder.remove() }
        let bad = try folder.write("func f() {}\n", to: "Bad.swift")
        try folder.write("/// A summary.\nfunc g() {}\n", to: "Good.swift")

        let outcome = command.run(arguments: ["docs", folder.path])

        #expect(outcome.status == 1)
        #expect(
            outcome.lines == [
                "\(bad):1:1: error: the function has no doc comment (REQ-DEV-4)",
                "docs: 1 findings in 2 files (REQ-DEV-4)",
            ]
        )
    }

    @Test
    internal func `REQ-DEV-4 docs exits with 0 when nothing is found`() throws {
        let folder = try TemporaryFolder()
        defer { folder.remove() }
        let good = try folder.write("/// A summary.\nfunc g() {}\n", to: "Good.swift")

        let outcome = command.run(arguments: ["docs", good, folder.path])

        #expect(
            outcome == GateOutcome(lines: ["docs: 0 findings in 2 files (REQ-DEV-4)"], status: 0))
    }

    @Test
    internal func `REQ-DEV-4 docs exits with 2 on a path or a file it cannot read`() throws {
        let folder = try TemporaryFolder()
        defer { folder.remove() }
        let missing = folder.path + "/Missing"
        let binary = try folder.write(Data([0xFF, 0xFE, 0xFD]), to: "Binary.swift")

        let noPath = command.run(arguments: ["docs", missing])
        let noText = command.run(arguments: ["docs", folder.path])

        #expect(
            noPath == GateOutcome(lines: ["error: no such file or folder: \(missing)"], status: 2))
        #expect(noText == GateOutcome(lines: ["error: cannot read \(binary)"], status: 2))
    }

    @Test(arguments: [(9, 0, "ok: 90.0%"), (8, 1, "error: under the floor: 80.0%")])
    internal func `P-DEV-1 coverage exits with 1 under the floor`(
        covered: Int,
        status: Int32,
        verdict: String
    ) throws {
        let folder = try TemporaryFolder()
        defer { folder.remove() }
        let source = try folder.write("", to: "Sources/Package/A.swift")
        let lines = "{\"count\": 10, \"covered\": \(covered)}"
        let file = "{\"filename\": \"\(source)\", \"summary\": {\"lines\": \(lines)}}"
        let report = try folder.write("{\"data\": [{\"files\": [\(file)]}]}", to: "report.json")

        let outcome = command.run(arguments: ["coverage", report, folder.path])

        let expected = "coverage: \(verdict), \(covered) of 10 lines (floor 90%, P-DEV-1)"
        #expect(outcome == GateOutcome(lines: [expected], status: status))
    }

    @Test
    internal func `REQ-DEV-6 coverage exits with 2 on a report it cannot read`() throws {
        let folder = try TemporaryFolder()
        defer { folder.remove() }
        let missing = folder.path + "/missing.json"
        let wrong = try folder.write("[]", to: "wrong.json")

        let noFile = command.run(arguments: ["coverage", missing, folder.path])
        let noReport = command.run(arguments: ["coverage", wrong, folder.path])

        #expect(noFile == GateOutcome(lines: ["error: cannot read \(missing)"], status: 2))
        #expect(noReport == GateOutcome(lines: ["error: cannot read \(wrong)"], status: 2))
    }

    @Test
    internal func `D-58 versions exits with 0 on the right versions and with 1 on a wrong one`() {
        let old = GateCommand(
            runner: StubCommandRunner(xcode: "Xcode 26.0\n", swiftLint: "0.65.1\n"))

        let right = command.run(arguments: ["versions"])
        let wrong = old.run(arguments: ["versions"])

        #expect(right.status == 0)
        #expect(right.lines.count == 1)
        #expect(wrong.status == 1)
        #expect(wrong.lines.count == 1)
        #expect(wrong.lines.first?.hasPrefix("error: Xcode (P-VER-5) is \"Xcode 26.0\"") == true)
    }
}
