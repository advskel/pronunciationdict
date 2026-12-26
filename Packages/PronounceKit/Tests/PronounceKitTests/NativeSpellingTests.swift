import Testing

@testable import PronounceKit

/// Tests of a native form through the record and the entry (REQ-ENT-10, REQ-REC-2, REQ-REC-3,
/// D-472 to D-474).
internal struct NativeSpellingTests {
    /// A record line of the name *Wei* with one native form.
    ///
    /// - Parameters:
    ///   - form: The form's fields, inside its braces.
    ///   - kind: The kind's code.
    /// - Returns: The line.
    private static func line(_ form: String, kind: String = "name") -> String {
        #"{"spelling": "Wei", "kind": "\#(kind)", "prons": [{"ipa": "weɪ", "lang": "en-US", "#
            + #""tags": []}, {\#(form)}]}"#
    }

    /// The problem reading a line gives.
    ///
    /// - Parameter line: The line.
    /// - Returns: The error, or nil when the line reads.
    private static func error(_ line: String) -> RecordError? {
        do {
            _ = try RecordReader.read(line)
            return nil
        } catch {
            return error
        }
    }

    @Test(arguments: [
        #""ipa": "weɪ̯˧˥", "lang": "zh", "label": "original", "written": "韦", "#
            + #""traditional": "韋", "tags": []"#,
        #""lang": "zh", "label": "original", "written": "魏", "tags": []"#,
        #""ipa": "weɪ̯˥˩", "lang": "zh", "label": "original", "tags": []"#,
        #""lang": "zh", "label": "original", "tags": []"#,
    ])
    internal func `REQ-REC-2 a native form is read and written with the parts it has`(
        _ form: String
    ) throws {
        let line = Self.line(form)
        #expect(RecordWriter.line(for: try RecordReader.read(line)) == line)
    }

    @Test
    internal func `REQ-ENT-10 a language alone is for a name only`() {
        let alone = #""lang": "zh", "label": "original", "tags": []"#
        #expect(Self.error(Self.line(alone)) == nil)
        #expect(Self.error(Self.line(alone, kind: "word")) != nil)
    }

    @Test(arguments: [
        #""ipa": "weɪ", "lang": "en-US", "written": "Wei", "tags": []"#,
        #""lang": "en-US", "tags": []"#,
        #""lang": "ja", "label": "original", "written": "韦", "traditional": "韋", "tags": []"#,
        #""lang": "zh", "label": "original", "written": "魏", "traditional": "魏", "tags": []"#,
        #""lang": "zh", "label": "original", "traditional": "魏", "tags": []"#,
        #""lang": "zh", "label": "original", "written": "", "tags": []"#,
    ])
    internal func `REQ-REC-3 a native form that breaks a rule is refused`(_ form: String) {
        #expect(Self.error(Self.line(form)) != nil)
    }

    @Test
    internal func `P-ENT-10 a native spelling has at most 64 characters`() {
        let form = { (count: Int) in
            #""lang": "th", "label": "original", "tags": [], "written": ""#
                + String(repeating: "ก", count: count) + #"""#
        }
        #expect(Self.error(Self.line(form(64))) == nil)
        #expect(Self.error(Self.line(form(65))) != nil)
    }

    @Test
    internal func `D-499 the invisible joiners stand inside a native spelling alone`() throws {
        let form = { (text: String) in
            #""lang": "fa", "label": "original", "tags": [], "written": ""# + text + #"""#
        }
        // Persian *Hosseinzadeh* is written with U+200C, and a joiner is kept as it is.
        let record = try RecordReader.read(Self.line(form(#"حسین\u200Cزاده"#)))
        #expect(record.pronunciations.last?.written?.text == "حسین\u{200C}زاده")
        #expect(Self.error(Self.line(form(#"حسین\u200Dزاده"#))) == nil)
        // At an end, twice over, or alone it says nothing, and other marks stay refused.
        for text in [
            #"حسین\u200C"#, #"\u200Dحسین"#, #"ح\u200C\u200Dس"#, #"\u200C"#, #"ح\u200Bس"#,
            #"ح \u200C"#,
        ] {
            #expect(Self.error(Self.line(form(text))) != nil, "\(text)")
        }
        // Nowhere else.
        let spelling =
            #"{"spelling": "We\u200Ci", "kind": "name", "prons": [{"ipa": "weɪ", "#
            + #""lang": "en-US", "tags": []}]}"#
        #expect(Self.error(spelling) != nil)
    }

    @Test
    internal func `D-474 only Chinese is written in simplified characters`() throws {
        let spelling = { (word: String, code: String) throws in
            NativeSpelling.simplified(word, language: try #require(LanguageTag(code)))
        }
        #expect(try spelling("韋", "zh") == NativeSpelling("韦", traditional: "韋"))
        #expect(try spelling("魏", "zh") == NativeSpelling("魏"))
        #expect(try spelling("韦", "zh") == NativeSpelling("韦"))
        #expect(try spelling("高橋", "ja") == NativeSpelling("高橋"))
    }

    @Test
    internal func `REQ-UI-11 a spelling that differs only in capitals is not shown`() {
        #expect(!NativeSpelling("strapáč").isShown(beside: "Strapáč"))
        #expect(NativeSpelling("Gonçalves").isShown(beside: "Goncalves"))
        #expect(NativeSpelling("高橋").isShown(beside: "Takahashi"))
    }

    @Test
    internal func `REQ-USR-2 a copy of an entry keeps its native forms`() throws {
        let chinese = try #require(LanguageTag("zh"))
        let source = [SourceCode(rawValue: "wikidata")]
        let entry = try Entry(
            spelling: "Wei",
            kind: .name,
            pronunciations: [
                Pronunciation(
                    ipa: "weɪ",
                    language: .americanEnglish,
                    label: .common,
                    sources: source,
                    confidence: 0.9
                ),
                Pronunciation(
                    ipa: "",
                    language: chinese,
                    label: .original,
                    sources: source,
                    confidence: 0.9,
                    written: NativeSpelling("韦", traditional: "韋")
                ),
            ]
        )
        #expect(try EntryCopy.entries(from: EntryCopy.text(of: [entry])) == [entry])
    }
}
