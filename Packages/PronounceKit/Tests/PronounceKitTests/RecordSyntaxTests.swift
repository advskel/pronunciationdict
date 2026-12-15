import Testing

@testable import PronounceKit

/// Tests of the strict check that a line is one JSON object (REQ-REC-3, R1-16, R1-22).
internal struct RecordSyntaxTests {
    /// Lines that are one JSON object, with each part of the grammar.
    private static let objects: [String] = [
        "{}", " { } ", "\t{\"a\": 1}\r", #"{"a": "b", "c": [], "d": {}}"#,
        #"{"a": [1, -2, 0, 0.5, -0.25e3, 1E+2, 3e-1, true, false, null, "x"]}"#,
        #"{"a": "\" \\ \/ \b \f \n \r \t é é 😀"}"#, #"{"a": [[], [{}]]}"#,
        "{\"a\": \"Łódź 😀\"}", #"{"a": 1, "a": 2}"#,
    ]

    /// Lines that are not one JSON object, each for a reason Foundation's reader may let pass.
    private static let notObjects: [String] = [
        "", "   ", "[]", "\"a\"", "1", "null", "{", "}", "{} {}", "{}x",
        // Trailing commas and a byte-order mark (R1-16).
        #"{"a": 1,}"#, #"{"a": [1,]}"#, #"{"a": [1,],}"#, "\u{FEFF}{}", "{,}", "[,]",
        // Keys and separators.
        #"{a: 1}"#, #"{'a': 1}"#, #"{"a" 1}"#, #"{"a": 1 "b": 2}"#, #"{"a": }"#, #"{1: 2}"#,
        // Words and numbers.
        #"{"a": tru}"#, #"{"a": nul}"#, #"{"a": fals}"#, #"{"a": 01}"#, #"{"a": 1.}"#,
        #"{"a": .5}"#, #"{"a": +1}"#, #"{"a": -}"#, #"{"a": 1e}"#, #"{"a": 1e+}"#,
        #"{"a": NaN}"#, #"{"a": 0x1}"#,
        // Strings: control characters, escapes, and halves of surrogate pairs (R1-22).
        "{\"a\": \"x\ty\"}", #"{"a": "\x"}"#, #"{"a": "\u12"}"#, #"{"a": "\u12g4"}"#,
        #"{"a": "\u+123"}"#, #"{"a": "\ud800"}"#, #"{"a": "\udc00"}"#, #"{"a": "\ud800A"}"#,
        #"{"a": "\ud800x"}"#, #"{"a": "x"#, #"{"a": "x\"#,
        // Arrays.
        #"{"a": [1 2]}"#, #"{"a": [}"#,
    ]

    @Test(arguments: objects)
    internal func `REQ-REC-3 a line that is one JSON object passes`(_ line: String) {
        #expect(RecordSyntax.isOneObject(line))
    }

    @Test(arguments: notObjects)
    internal func `REQ-REC-3 a line that is not one JSON object is refused (R1-16)`(
        _ line: String
    ) {
        #expect(!RecordSyntax.isOneObject(line))
    }

    @Test
    internal func `REQ-REC-3 nesting deeper than Foundation reads is refused (R1-16)`() {
        let deep = 600
        let line =
            "{\"a\": " + String(repeating: "[", count: deep)
            + String(repeating: "]", count: deep) + "}"
        #expect(!RecordSyntax.isOneObject(line))
        let shallow = 100
        let fine =
            "{\"a\": " + String(repeating: "[", count: shallow)
            + String(repeating: "]", count: shallow) + "}"
        #expect(RecordSyntax.isOneObject(fine))
    }
}
