import Foundation
import Testing

@testable import PronouncePipeline

/// Tests of reading a gzip file's lines as a stream (D-139).
internal struct GzipLineStreamTests {
    /// A few bytes at a time, so that one line spans several reads and inflater steps.
    private static let smallChunk = 7

    /// The trailer's size field, its last four bytes.
    private static let sizeFieldLength = 4

    /// The lines of a fixture.
    ///
    /// - Parameter name: The fixture's name.
    /// - Returns: Its lines.
    /// - Throws: `PipelineError` when it cannot be read.
    private static func lines(of name: String) throws(PipelineError) -> [String] {
        try lines(at: Fixture.folder.appendingPathComponent(name), path: name)
    }

    /// The lines of a gzip file, read a chunk of a given size at a time.
    ///
    /// - Parameters:
    ///   - url: The file.
    ///   - path: Its path, for errors.
    ///   - chunk: How many bytes are read or inflated at a time.
    /// - Returns: Its lines.
    /// - Throws: `PipelineError` when it cannot be read.
    private static func lines(at url: URL, path: String, chunk: Int = GzipReader.defaultChunk)
        throws(PipelineError) -> [String]
    {
        var lines: [String] = []
        var stream = GzipLineStream(url: url, path: path)
        stream.chunk = chunk
        try stream.forEachLine { line in
            lines.append(String(bytes: line, encoding: .utf8) ?? "")
        }
        return lines
    }

    /// Writes gzip bytes to a temporary file and reads its lines a few bytes at a time.
    ///
    /// - Parameter data: The gzip file's bytes.
    /// - Returns: Its lines.
    /// - Throws: `PipelineError` when it cannot be read, or an error when it cannot be written.
    private static func smallChunkLines(of data: Data) throws -> [String] {
        let root = try TemporaryRoot()
        try root.write(data, to: "f.gz")
        return try lines(
            at: root.url.appendingPathComponent("f.gz"), path: "f.gz", chunk: smallChunk)
    }

    @Test
    internal func `D-139 the lines are read in order, the last without a line break`() throws {
        #expect(try Self.lines(of: "lines.gz") == ["one", "two", "three", "four"])
    }

    @Test
    internal func `D-139 a line that spans several reads and inflater steps is read whole`()
        throws
    {
        let lines = (1...40).map { "line \($0) " + String(repeating: "abc", count: $0) }
        let packed = try GzipWriter.gzip(Data(lines.joined(separator: "\n").utf8))
        #expect(try Self.smallChunkLines(of: packed) == lines)
    }

    @Test
    internal func `D-139 a trailer that gives another size is refused`() throws {
        var packed = try GzipWriter.gzip(Data("one\ntwo\n".utf8))
        let sizeIndex = packed.endIndex - Self.sizeFieldLength
        packed[sizeIndex] ^= 1
        #expect(
            throws: PipelineError.unreadableFile(
                file: "f.gz",
                reason: "its trailer gives another size: a damaged file, or several members")
        ) {
            try Self.smallChunkLines(of: packed)
        }
    }

    @Test
    internal func `D-139 a cut-off file, not gzip, a second member, or no file is refused`() {
        #expect(
            throws: PipelineError.unreadableFile(
                file: "cut-off.gz", reason: "the deflate data is damaged")
        ) {
            try Self.lines(of: "cut-off.gz")
        }
        #expect(
            throws: PipelineError.unreadableFile(
                file: "cmudict.dict", reason: "it is not a gzip file")
        ) {
            try Self.lines(of: "cmudict.dict")
        }
        #expect(
            throws: PipelineError.unreadableFile(file: "missing.gz", reason: "it cannot be opened")
        ) {
            try Self.lines(of: "missing.gz")
        }
        #expect(
            throws: PipelineError.unreadableFile(
                file: "two-members.gz",
                reason: "its trailer gives another size: a damaged file, or several members")
        ) {
            try Self.lines(of: "two-members.gz")
        }
    }
}
