import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of reading a file of records that must be valid whole: the override list and the
/// fixture's records (REQ-IMP-2, D-119).
internal struct RecordFileReaderTests {
    /// One valid line of a word.
    ///
    /// - Parameter spelling: The word.
    /// - Returns: The line, without its line break.
    private static func line(_ spelling: String) -> String {
        #"{"spelling": "\#(spelling)", "kind": "word", "#
            + #""prons": [{"ipa": "lid", "lang": "en-US", "tags": []}]}"#
    }

    @Test
    internal func `REQ-REC-3 a file with CRLF line endings is read line by line (R1-21)`() throws {
        let unix = Self.line("lead") + "\n" + Self.line("lede") + "\n"
        let windows = Self.line("lead") + "\r\n" + Self.line("lede") + "\r\n"
        for text in [unix, windows] {
            let records = try RecordFileReader.records(
                from: text, file: "f.jsonl", isFromOverrideList: false)
            #expect(records.map(\.spelling) == ["lead", "lede"])
        }
        // An invalid line is named by its own number, whatever the line endings.
        for text in [unix + "{}\n", windows + "{}\r\n"] {
            #expect {
                try RecordFileReader.records(from: text, file: "f.jsonl", isFromOverrideList: true)
            } throws: { error in
                guard case PipelineError.invalidRecord(let file, let line, _) = error else {
                    return false
                }
                return file == "f.jsonl" && line == 3
            }
        }
    }
}
