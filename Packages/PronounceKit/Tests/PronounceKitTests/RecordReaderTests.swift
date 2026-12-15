import Testing

@testable import PronounceKit

/// Tests of the record reader: JSON into fields (`04` §2, REQ-REC-1, REQ-REC-3).
internal struct RecordReaderTests {
    /// The example record of `04` §2, joined into one line.
    internal static let example =
        #"{"spelling": "Peabody", "kind": "place", "context": "Peabody, Massachusetts", "#
        + #""detail": "city in Essex County", "#
        + #""prons": [{"ipa": "ˈpibədi", "lang": "en-US", "label": "local", "tags": []}]}"#

    /// The error reading a line throws.
    ///
    /// - Parameters:
    ///   - line: The line.
    ///   - isFromOverrideList: Whether it is from the override list.
    /// - Returns: The error, or nil when the line reads.
    private static func error(_ line: String, isFromOverrideList: Bool = false) -> RecordError? {
        do {
            _ = try RecordReader.read(line, isFromOverrideList: isFromOverrideList)
            return nil
        } catch {
            return error
        }
    }

    /// A record line of the word *Koch* with one pronunciation.
    ///
    /// - Parameters:
    ///   - pron: The pronunciation's fields, inside its braces.
    ///   - extra: More fields of the record, each with a leading comma.
    /// - Returns: The line.
    private static func line(pron: String = #""ipa": "kɑtʃ""#, extra: String = "") -> String {
        #"{"spelling": "Koch", "kind": "word"\#(extra), "prons": [{\#(pron)}]}"#
    }

    /// A record line with the given spelling, kind, and pronunciations.
    ///
    /// - Parameters:
    ///   - spelling: The spelling field's JSON value.
    ///   - kind: The kind field's JSON value.
    ///   - prons: The prons field's JSON value.
    /// - Returns: The line.
    private static func line(spelling: String, kind: String, prons: String) -> String {
        #"{"spelling": \#(spelling), "kind": \#(kind), "prons": \#(prons)}"#
    }

    @Test
    internal func `REQ-REC-1 the example record reads`() throws {
        let record = try RecordReader.read(Self.example)
        #expect(record.spelling == "Peabody")
        #expect(record.kind == .place)
        #expect(record.context == "Peabody, Massachusetts")
        #expect(record.detail == "city in Essex County")
        let pron = try #require(record.pronunciations.first)
        #expect(pron.ipa == "ˈpibədi")
        #expect(pron.language == .americanEnglish)
        #expect(pron.label == .local)
        #expect(pron.tags.isEmpty)
        #expect(pron.reviewed)
    }

    @Test
    internal func `REQ-REC-1 the optional fields take their defaults`() throws {
        let record = try RecordReader.read(Self.line())
        #expect(record.context.isEmpty)
        #expect(record.detail == nil)
        let pron = try #require(record.pronunciations.first)
        #expect(pron.language == .americanEnglish)
        #expect(pron.label == nil)
        #expect(pron.tags.isEmpty)
        #expect(pron.reviewed)
        let fields = #""ipa": "kɑtʃ", "tags": ["noun", "usage:a surname"], "reviewed": false"#
        let full = try RecordReader.read(Self.line(pron: fields, extra: #", "context": """#))
        #expect(full.pronunciations.first?.tags == [.noun, .usage("a surname")])
        #expect(full.pronunciations.first?.reviewed == false)
    }

    @Test
    internal func `REQ-REC-1 a required field must be present`() {
        #expect(
            Self.error(#"{"kind": "word", "prons": [{"ipa": "kɑtʃ"}]}"#)
                == RecordError(field: "spelling", problem: .missingField))
        #expect(
            Self.error(#"{"spelling": "Koch", "prons": [{"ipa": "kɑtʃ"}]}"#)
                == RecordError(field: "kind", problem: .missingField))
        #expect(
            Self.error(#"{"spelling": "Koch", "kind": "word"}"#)
                == RecordError(field: "prons", problem: .missingField))
        #expect(
            Self.error(Self.line(pron: #""lang": "en-US""#))
                == RecordError(field: "prons[0].ipa", problem: .missingField))
    }

    @Test
    internal func `REQ-REC-1 an unknown kind, label, or tag is rejected`() {
        #expect(
            Self.error(Self.line(spelling: #""Koch""#, kind: #""loanword""#, prons: "[]"))
                == RecordError(field: "kind", problem: .unknownKind("loanword")))
        #expect(
            Self.error(Self.line(pron: #""ipa": "kɑtʃ", "label": "common""#))
                == RecordError(field: "prons[0].label", problem: .labelNotAllowed("common")))
        #expect(
            Self.error(Self.line(pron: #""ipa": "kɑtʃ", "label": "checked""#))
                == RecordError(field: "prons[0].label", problem: .labelNotAllowed("checked")))
        #expect(
            Self.error(Self.line(pron: #""ipa": "kɑtʃ", "tags": ["noun", "pron"]"#))
                == RecordError(field: "prons[0].tags[1]", problem: .unknownTag("pron")))
    }

    @Test
    internal func `REQ-REC-3 an unknown field is rejected`() {
        #expect(
            Self.error(Self.line(extra: #", "note": "x""#))
                == RecordError(field: "note", problem: .unknownField))
        #expect(
            Self.error(Self.line(pron: #""ipa": "kɑtʃ", "lable": "local""#))
                == RecordError(field: "prons[0].lable", problem: .unknownField))
        #expect(
            Self.error(Self.line(pron: #""ipa": "kɑtʃ", "respelling": "KAHCH""#))
                == RecordError(field: "prons[0].respelling", problem: .unknownField))
    }

    @Test
    internal func `REQ-REC-3 a null is rejected`() {
        #expect(
            Self.error(Self.line(extra: #", "detail": null"#))
                == RecordError(field: "detail", problem: .nullValue))
        #expect(
            Self.error(Self.line(spelling: #""Koch""#, kind: #""word""#, prons: "null"))
                == RecordError(field: "prons", problem: .nullValue))
        #expect(
            Self.error(Self.line(spelling: #""Koch""#, kind: #""word""#, prons: "[null]"))
                == RecordError(field: "prons[0]", problem: .nullValue))
    }

    @Test
    internal func `REQ-REC-3 a value of the wrong type is rejected`() {
        #expect(
            Self.error(Self.line(spelling: "7", kind: #""word""#, prons: #"[{"ipa": "kɑtʃ"}]"#))
                == RecordError(field: "spelling", problem: .wrongType))
        #expect(
            Self.error(Self.line(pron: #""ipa": "kɑtʃ", "reviewed": 1"#))
                == RecordError(field: "prons[0].reviewed", problem: .wrongType))
        #expect(
            Self.error(Self.line(pron: #""ipa": "kɑtʃ", "tags": "noun""#))
                == RecordError(field: "prons[0].tags", problem: .wrongType))
        #expect(
            Self.error(Self.line(spelling: #""Koch""#, kind: #""word""#, prons: #"{"ipa": "a"}"#))
                == RecordError(field: "prons", problem: .wrongType))
        #expect(
            Self.error(Self.line(spelling: #""Koch""#, kind: #""word""#, prons: #"["kɑtʃ"]"#))
                == RecordError(field: "prons[0]", problem: .wrongType))
    }

    @Test
    internal func `REQ-REC-3 a blank line or a line that is not one object is rejected`() {
        #expect(Self.error("") == RecordError(field: "", problem: .blankLine))
        #expect(Self.error("  \t") == RecordError(field: "", problem: .blankLine))
        #expect(Self.error("[]") == RecordError(field: "", problem: .notOneObject))
        #expect(Self.error("{") == RecordError(field: "", problem: .notOneObject))
        #expect(Self.error(Self.line() + " {}") == RecordError(field: "", problem: .notOneObject))
        #expect(Self.error("\"Koch\"") == RecordError(field: "", problem: .notOneObject))
    }

    @Test
    internal func `REQ-REC-3 a trailing comma or a byte-order mark is refused (R1-16)`() throws {
        let notOne = RecordError(field: "", problem: .notOneObject)
        #expect(Self.error(Self.line(pron: #""ipa": "kɑtʃ","#)) == notOne)
        #expect(Self.error(Self.line(pron: #""ipa": "kɑtʃ", "tags": ["noun",]"#)) == notOne)
        #expect(
            Self.error(#"{"spelling": "Koch", "kind": "word", "prons": [{"ipa": "kɑtʃ"},]}"#)
                == notOne)
        #expect(Self.error(Self.line() + ",") == notOne)
        #expect(
            Self.error(#"{"spelling": "Koch", "kind": "word", "prons": [{"ipa": "kɑtʃ"}],}"#)
                == notOne)
        #expect(Self.error("\u{FEFF}" + Self.example) == notOne)
        #expect(try RecordReader.read(Self.example).spelling == "Peabody")
    }

    @Test
    internal func `REQ-REC-3 a null or a non-string inside tags is named by its index (R1-22)`() {
        #expect(
            Self.error(Self.line(pron: #""ipa": "kɑtʃ", "tags": ["noun", null]"#))
                == RecordError(field: "prons[0].tags[1]", problem: .nullValue))
        #expect(
            Self.error(Self.line(pron: #""ipa": "kɑtʃ", "tags": [1]"#))
                == RecordError(field: "prons[0].tags[0]", problem: .wrongType))
        #expect(
            Self.error(Self.line(pron: #""ipa": "kɑtʃ", "tags": null"#))
                == RecordError(field: "prons[0].tags", problem: .nullValue))
        #expect(
            Self.error(Self.line(pron: #""ipa": "kɑtʃ", "tags": {}"#))
                == RecordError(field: "prons[0].tags", problem: .wrongType))
    }

    @Test
    internal func `REQ-REC-3 half a surrogate pair is a line that is not JSON (R1-22)`() throws {
        let notOne = RecordError(field: "", problem: .notOneObject)
        #expect(Self.error(Self.line(extra: #", "detail": "a\ud800b""#)) == notOne)
        #expect(Self.error(Self.line(extra: #", "detail": "a\udc00b""#)) == notOne)
        let pair = try RecordReader.read(Self.line(extra: #", "detail": "a\ud83d\ude00""#))
        #expect(pair.detail == "a😀")
    }

    @Test
    internal func `D-87 a key written twice keeps its first value`() throws {
        let record = try RecordReader.read(Self.line(extra: #", "kind": "name""#))
        #expect(record.kind == .word)
        let pron = #""ipa": "kɑtʃ", "lang": "de", "ipa": "bɑx", "lang": "en-US""#
        let inner = try RecordReader.read(Self.line(pron: pron))
        #expect(inner.pronunciations.first?.ipa == "kɑtʃ")
        #expect(inner.pronunciations.first?.language == LanguageTag("de"))
    }

    @Test
    internal func `REQ-REC-1 an error names its field for the log`() {
        let error = RecordError(field: "prons[0].lang", problem: .malformedLanguage("x"))
        #expect(error.description == #"prons[0].lang: malformedLanguage("x")"#)
        #expect(RecordError(field: "", problem: .blankLine).description == "blankLine")
    }
}
