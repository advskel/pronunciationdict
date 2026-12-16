import Foundation
import Testing

@testable import PronounceGate

/// Tests of the coverage check (REQ-DEV-6) against the floor of P-DEV-1.
internal struct CoverageCheckerTests {
    /// Runs the coverage check for the package at `/Package` on a made-up report.
    ///
    /// - Parameter files: Each file's path, with its lines that can run and its lines that ran.
    /// - Returns: The package's coverage over its own sources.
    /// - Throws: An error if the report cannot be read back.
    private func result(_ files: [String: CoverageExport.Lines]) throws -> CoverageResult {
        let entries = files.map { name, lines in
            let summary = "{\"lines\": {\"count\": \(lines.count), \"covered\": \(lines.covered)}}"
            return "{\"filename\": \"\(name)\", \"summary\": \(summary)}"
        }
        let report = "{\"data\": [{\"files\": [\(entries.joined(separator: ","))]}]}"
        return try CoverageChecker.result(report: Data(report.utf8), packagePath: "/Package")
    }

    @Test(arguments: [(89, false), (90, true), (91, true), (0, false), (100, true)])
    internal func `P-DEV-1 the floor is 90 percent of the lines`(covered: Int, passes: Bool) throws
    {
        let source = "/Package/Sources/Package/A.swift"
        let result = try result([source: CoverageExport.Lines(count: 100, covered: covered)])
        #expect(result == CoverageResult(covered: covered, lines: 100))
        #expect(result.meetsFloor == passes)
    }

    @Test
    internal func `P-DEV-1 the floor is not rounded`() throws {
        let source = "/Package/Sources/Package/A.swift"
        let under = try result([source: CoverageExport.Lines(count: 1_000, covered: 899)])
        let text = "coverage: error: under the floor: 89.9%, 899 of 1000 lines (floor 90%, P-DEV-1)"
        #expect(!under.meetsFloor)
        #expect(under.text == text)
    }

    @Test
    internal func `REQ-DEV-6 only the files under the package's Sources folder count`() throws {
        let untested = CoverageExport.Lines(count: 50, covered: 0)
        let result = try result([
            "/Package/Sources/Package/A.swift": CoverageExport.Lines(count: 10, covered: 9),
            "/Package/Sources/Package/Folder/B.swift": CoverageExport.Lines(count: 10, covered: 10),
            "/Package/Tests/PackageTests/ATests.swift": untested,
            "/Package/.build/out/test_entry_point.swift": untested,
            "/Other/Sources/Other/C.swift": untested,
            "/Package/SourcesToo/D.swift": untested,
        ])
        #expect(result == CoverageResult(covered: 19, lines: 20))
        #expect(result.meetsFloor)
        #expect(result.text == "coverage: ok: 95.0%, 19 of 20 lines (floor 90%, P-DEV-1)")
    }

    @Test
    internal func `REQ-DEV-6 a report with no line of the package's sources fails (R2-12)`()
        throws
    {
        let tests = "/Package/Tests/PackageTests/ATests.swift"
        let result = try result([tests: CoverageExport.Lines(count: 5, covered: 5)])
        let text =
            "coverage: error: the report measured no line of the package's sources "
            + "(floor 90%, P-DEV-1)"
        #expect(result == CoverageResult(covered: 0, lines: 0))
        #expect(!result.meetsFloor)
        #expect(result.text == text)
        #expect(!(try self.result([:])).meetsFloor)
    }

    @Test
    internal func `REQ-DEV-6 a file that is not a coverage report is an error`() {
        #expect(throws: DecodingError.self) {
            try CoverageChecker.result(report: Data("{}".utf8), packagePath: "/Package")
        }
    }
}
