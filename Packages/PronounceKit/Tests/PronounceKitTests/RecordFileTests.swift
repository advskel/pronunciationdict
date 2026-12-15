import Testing

@testable import PronounceKit

/// Tests of a whole file of records (`04` §2).
internal struct RecordFileTests {
    /// Two valid lines of the override list, each ending in a newline.
    private static let twoLines =
        #"{"spelling": "Koch", "kind": "word", "#
        + #""prons": [{"ipa": "kɑtʃ", "lang": "en-US", "tags": []}]}"# + "\n"
        + #"{"spelling": "marry", "kind": "word", "#
        + #""prons": [{"ipa": "ˈmæɹi", "lang": "en-US", "tags": []}]}"# + "\n"

    /// Reads a file that must hold only valid lines.
    ///
    /// - Parameter text: The file's text.
    /// - Returns: Its records.
    /// - Throws: `RecordError` for the first bad line.
    private static func records(_ text: String) throws -> [Record] {
        try RecordFile.read(text, isFromOverrideList: true).map { line in
            try line.result.get()
        }
    }

    @Test
    internal func `REQ-REC-3 the newline that ends a file starts no line`() throws {
        let lines = RecordFile.read(Self.twoLines, isFromOverrideList: true)
        #expect(lines.map(\.number) == [1, 2])
        #expect(try Self.records(Self.twoLines).map(\.spelling) == ["Koch", "marry"])
        #expect(RecordFile.read("").isEmpty)
        #expect(RecordFile.read("\n").map(\.number) == [1])
    }

    @Test
    internal func `REQ-REC-3 a blank line within a file is rejected and the rest still read`() {
        let text = Self.twoLines.replacingOccurrences(of: "}]}\n{", with: "}]}\n\n{")
        let lines = RecordFile.read(text, isFromOverrideList: true)
        #expect(lines.map(\.number) == [1, 2, 3])
        #expect((try? lines[0].result.get()) != nil)
        #expect(throws: RecordError(field: "", problem: .blankLine)) { try lines[1].result.get() }
        #expect((try? lines[2].result.get()) != nil)
    }

    @Test
    internal func `REQ-REC-3 lines that end in CRLF read as lines (R1-21)`() throws {
        let crlf = Self.twoLines.replacingOccurrences(of: "\n", with: "\r\n")
        #expect(try Self.records(crlf).map(\.spelling) == ["Koch", "marry"])
        let noFinalNewline = String(crlf.dropLast())  // "\r\n" is one Character.
        #expect(try Self.records(noFinalNewline).map(\.spelling) == ["Koch", "marry"])
        let blank = crlf.replacingOccurrences(of: "}]}\r\n{", with: "}]}\r\n\r\n{")
        let lines = RecordFile.read(blank, isFromOverrideList: true)
        #expect(lines.map(\.number) == [1, 2, 3])
        #expect(throws: RecordError(field: "", problem: .blankLine)) { try lines[1].result.get() }
        #expect(RecordFile.read("\r\n").map(\.number) == [1])
    }

    @Test
    internal func `REQ-REC-2 a file is written one record a line and reads back unchanged`() throws
    {
        #expect(RecordFile.write(try Self.records(Self.twoLines)) == Self.twoLines)
        #expect(RecordFile.write([]).isEmpty)
    }
}
