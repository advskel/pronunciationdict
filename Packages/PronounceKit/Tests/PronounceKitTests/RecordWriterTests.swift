import Testing

@testable import PronounceKit

/// Tests of the record writer (`04` §2, REQ-REC-2).
internal struct RecordWriterTests {
    @Test
    internal func `REQ-REC-2 the example reads and writes back byte for byte`() throws {
        let record = try RecordReader.read(RecordReaderTests.example)
        let line = RecordWriter.line(for: record)
        #expect(Array(line.utf8) == Array(RecordReaderTests.example.utf8))
        #expect(try RecordReader.read(line) == record)
    }

    @Test
    internal func `REQ-REC-2 fields in the table's order, with the example's defaults`() throws {
        let verb = RecordPronunciation(ipa: "lid", tags: [.verb])
        let noun = RecordPronunciation(ipa: "lɛd", tags: [.noun, .usage("metal")], reviewed: false)
        let record = try Record(spelling: "lead", kind: .word, pronunciations: [verb, noun])
        let expected =
            #"{"spelling": "lead", "kind": "word", "prons": [{"ipa": "lid", "lang": "en-US", "#
            + #""tags": ["verb"]}, {"ipa": "lɛd", "lang": "en-US", "#
            + #""tags": ["noun", "usage:metal"], "reviewed": false}]}"#
        #expect(RecordWriter.line(for: record) == expected)
        #expect(try RecordReader.read(expected) == record)
    }

    @Test
    internal func `REQ-REC-2 an original pronunciation writes its language and label`() throws {
        let german = try #require(LanguageTag("de"))
        let original = RecordPronunciation(ipa: "kɔx", language: german, label: .original)
        let record = try Record(
            spelling: "Koch",
            kind: .name,
            pronunciations: [RecordPronunciation(ipa: "kɑtʃ"), original],
            detail: "surname"
        )
        let expected =
            #"{"spelling": "Koch", "kind": "name", "detail": "surname", "prons": ["#
            + #"{"ipa": "kɑtʃ", "lang": "en-US", "tags": []}, "#
            + #"{"ipa": "kɔx", "lang": "de", "label": "original", "tags": []}]}"#
        #expect(RecordWriter.line(for: record) == expected)
    }

    @Test
    internal func `D-158 a reference is written after the detail and read back`() throws {
        let record = try Record(
            spelling: "Koch",
            kind: .person,
            pronunciations: [RecordPronunciation(ipa: "kɑtʃ")],
            context: "Ed Koch",
            detail: "Mayor of New York City",
            reference: "Ed Koch"
        )
        let expected =
            #"{"spelling": "Koch", "kind": "person", "context": "Ed Koch", "#
            + #""detail": "Mayor of New York City", "ref": "Ed Koch", "prons": ["#
            + #"{"ipa": "kɑtʃ", "lang": "en-US", "tags": []}]}"#
        #expect(RecordWriter.line(for: record) == expected)
        #expect(try RecordReader.read(expected) == record)
        #expect(try RecordReader.read(expected).reference == "Ed Koch")
    }

    @Test
    internal func `D-158 a reference is checked as other text is`() {
        let pron = [RecordPronunciation(ipa: "kɑtʃ")]
        #expect(throws: RecordError(field: "ref", problem: .emptyText)) {
            try Record(spelling: "Koch", kind: .name, pronunciations: pron, reference: "")
        }
        #expect(throws: RecordError(field: "ref", problem: .paddedText)) {
            try Record(spelling: "Koch", kind: .name, pronunciations: pron, reference: "Koch ")
        }
        #expect(throws: RecordError(field: "ref", problem: .wrongType)) {
            try RecordReader.read(
                #"{"spelling": "Koch", "kind": "name", "ref": 1, "prons": [{"ipa": "kɑtʃ"}]}"#)
        }
    }

    @Test
    internal func `REQ-REC-2 text has only the escapes JSON requires`() throws {
        let record = try Record(
            spelling: #"Say "Ah"\"#,
            kind: .topic,
            pronunciations: [RecordPronunciation(ipa: "ɑ")],
            context: "AC/DC: Łódź"
        )
        let line = RecordWriter.line(for: record)
        #expect(line.contains(#""spelling": "Say \"Ah\"\\""#))
        #expect(line.contains(#""context": "AC/DC: Łódź""#))
        #expect(try RecordReader.read(line) == record)
    }

    @Test
    internal func `REQ-REC-2 control characters are escaped`() {
        // A checked record cannot hold one, but the writer escapes every character JSON requires.
        let text = "a\"\\\n\r\t\u{08}\u{0C}\u{01}\u{1F}b"
        #expect(RecordWriter.string(text) == #""a\"\\\n\r\t\b\f\u0001\u001fb""#)
    }

    @Test
    internal func `REQ-REC-2 the same record always gives the same bytes`() throws {
        let record = try RecordReader.read(RecordReaderTests.example)
        let lines = (0..<10).map { _ in RecordWriter.line(for: record) }
        #expect(Set(lines).count == 1)
    }
}
