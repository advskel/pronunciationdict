import Foundation
import Testing

@testable import PronouncePipeline

/// Tests of reading a gzip file's lines as a stream (D-139).
internal struct GzipLineStreamTests {
    /// The lines of a fixture.
    ///
    /// - Parameter name: The fixture's name.
    /// - Returns: Its lines.
    /// - Throws: `PipelineError` when it cannot be read.
    private static func lines(of name: String) throws(PipelineError) -> [String] {
        var lines: [String] = []
        let url = Fixture.folder.appendingPathComponent(name)
        try GzipLineStream(url: url, path: name).forEachLine { line in
            lines.append(String(bytes: line, encoding: .utf8) ?? "")
        }
        return lines
    }

    @Test
    internal func `D-139 the lines are read in order, the last without a line break`() throws {
        #expect(try Self.lines(of: "lines.gz") == ["one", "two", "three", "four"])
    }

    @Test
    internal func `D-139 a cut-off file, not gzip, a second member, or no file is refused`() {
        #expect(throws: PipelineError.self) {
            try Self.lines(of: "cut-off.gz")
        }
        #expect(throws: PipelineError.self) {
            try Self.lines(of: "cmudict.dict")
        }
        #expect(throws: PipelineError.self) {
            try Self.lines(of: "missing.gz")
        }
        #expect(throws: PipelineError.self) {
            try Self.lines(of: "two-members.gz")
        }
    }
}
