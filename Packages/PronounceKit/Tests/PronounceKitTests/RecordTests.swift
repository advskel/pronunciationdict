import Testing

@testable import PronounceKit

/// Tests of the rules a record is checked against (`04` §1, REQ-REC-1, REQ-REC-3).
internal struct RecordTests {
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

    /// A record line of *Koch* with the given kind and pronunciations.
    ///
    /// - Parameters:
    ///   - kind: The kind's code.
    ///   - spelling: The spelling.
    ///   - extra: More fields of the record, each with a leading comma.
    ///   - prons: The prons field's JSON value.
    /// - Returns: The line.
    private static func line(
        kind: String,
        spelling: String = "Koch",
        extra: String = "",
        prons: String = #"[{"ipa": "kɑtʃ"}]"#
    ) -> String {
        #"{"spelling": "\#(spelling)", "kind": "\#(kind)"\#(extra), "prons": \#(prons)}"#
    }

    @Test
    internal func `REQ-REC-1 a record that breaks a rule of section 1 is rejected`() {
        #expect(
            Self.error(Self.line(extra: #", "context": "Koch, Texas""#))
                == RecordError(field: "context", problem: .entry(.contextNotAllowed)))
        #expect(
            Self.error(Self.line(kind: "place"))
                == RecordError(field: "context", problem: .entry(.contextRequired)))
        // D-395: a brand may say only what the spelling is.
        #expect(Self.error(Self.line(kind: "brand")) == nil)
        #expect(
            Self.error(Self.line(kind: "word", prons: "[]"))
                == RecordError(field: "prons", problem: .entry(.noPronunciations)))
        #expect(
            Self.error(Self.line(pron: #""ipa": "ˈkɑtʃ""#))
                == RecordError(field: "prons[0].ipa", problem: .entry(.notStoredForm("kɑtʃ"))))
        let unknown = EntryError.invalidAmericanIPA(.unknownSymbol("/"))
        #expect(
            Self.error(Self.line(pron: #""ipa": "/kɑtʃ/""#))
                == RecordError(field: "prons[0].ipa", problem: .entry(unknown)))
        let digit = EntryError.invalidOriginalIPA(.disallowedSymbol("1"))
        #expect(
            Self.error(Self.line(pron: #""ipa": "kɔx1", "lang": "de", "label": "original""#))
                == RecordError(field: "prons[0].ipa", problem: .entry(digit)))
    }

    @Test
    internal func `REQ-REC-3 empty or padded text is rejected`() {
        #expect(
            Self.error(Self.line(kind: "word", spelling: ""))
                == RecordError(field: "spelling", problem: .emptyText))
        #expect(
            Self.error(Self.line(kind: "word", spelling: " Koch"))
                == RecordError(field: "spelling", problem: .paddedText))
        #expect(
            Self.error(Self.line(extra: #", "detail": "a name ""#))
                == RecordError(field: "detail", problem: .paddedText))
        #expect(
            Self.error(Self.line(extra: #", "detail": """#))
                == RecordError(field: "detail", problem: .emptyText))
        #expect(
            Self.error(Self.line(kind: "place", extra: #", "context": " Koch""#))
                == RecordError(field: "context", problem: .paddedText))
        #expect(
            Self.error(Self.line(pron: #""ipa": "kɑtʃ", "tags": ["usage: x"]"#))
                == RecordError(field: "prons[0].tags[0]", problem: .paddedText))
        #expect(
            Self.error(Self.line(pron: #""ipa": "kɑtʃ", "tags": ["usage:"]"#))
                == RecordError(field: "prons[0].tags[0]", problem: .emptyText))
    }

    @Test
    internal func `REQ-REC-3 a line break or control character in text is rejected`() {
        #expect(
            Self.error(Self.line(kind: "word", spelling: #"Ko\nch"#))
                == RecordError(field: "spelling", problem: .controlCharacter))
        #expect(
            Self.error(Self.line(extra: #", "detail": "a\u0000b""#))
                == RecordError(field: "detail", problem: .controlCharacter))
        #expect(
            Self.error(Self.line(extra: #", "detail": "a b""#))
                == RecordError(field: "detail", problem: .controlCharacter))
    }

    @Test
    internal func `D-164 text with an invisible format character is rejected`() {
        #expect(
            Self.error(Self.line(kind: "word", spelling: #"Ko\u200Bch"#))
                == RecordError(field: "spelling", problem: .controlCharacter))
        #expect(
            Self.error(Self.line(extra: #", "detail": "a\uFEFFb""#))
                == RecordError(field: "detail", problem: .controlCharacter))
        #expect(
            Self.error(Self.line(extra: #", "detail": "soft\u00ADhyphen""#))
                == RecordError(field: "detail", problem: .controlCharacter))
    }

    @Test
    internal func `REQ-REC-3 a spelling that folds to nothing is rejected`() {
        #expect(
            Self.error(Self.line(kind: "word", spelling: "..."))
                == RecordError(field: "spelling", problem: .emptySearchKey))
    }

    @Test
    internal func `REQ-REC-3 a pronunciation or tag given twice is rejected`() {
        #expect(
            Self.error(Self.line(kind: "word", prons: #"[{"ipa": "kɑtʃ"}, {"ipa": "kɑtʃ"}]"#))
                == RecordError(field: "prons[1]", problem: .duplicatePronunciation("kɑtʃ")))
        #expect(
            Self.error(Self.line(pron: #""ipa": "kɑtʃ", "tags": ["noun", "noun"]"#))
                == RecordError(field: "prons[0].tags[1]", problem: .duplicateTag("noun")))
        let twoLanguages =
            #"[{"ipa": "kɔx", "lang": "de", "label": "original"}, "#
            + #"{"ipa": "kɔx", "lang": "nl", "label": "original"}]"#
        #expect(Self.error(Self.line(kind: "word", prons: twoLanguages)) == nil)
    }

    @Test
    internal func `REQ-REC-3 a malformed language code is rejected`() {
        #expect(
            Self.error(Self.line(pron: #""ipa": "kɑtʃ", "lang": "en-us""#))
                == RecordError(field: "prons[0].lang", problem: .malformedLanguage("en-us")))
        #expect(
            Self.error(Self.line(pron: #""ipa": "kɑtʃ", "lang": """#))
                == RecordError(field: "prons[0].lang", problem: .malformedLanguage("")))
    }

    @Test(arguments: ["en", "en-GB", "en-AU", "en-Latn-GB", "und", "mul", "zxx"])
    internal func `D-151 English, und, mul, and zxx are no original language`(_ code: String) {
        let problem = RecordProblem.entry(.notOriginalLanguage(code))
        #expect(
            Self.error(Self.line(pron: #""ipa": "kɔx", "lang": "\#(code)", "label": "original""#))
                == RecordError(field: "prons[0].lang", problem: problem))
        #expect(
            Self.error(Self.line(pron: #""ipa": "kɔx", "lang": "\#(code)""#))
                == RecordError(field: "prons[0].lang", problem: problem))
    }

    @Test
    internal func `D-151 other languages, and en-US itself, pass the language check`() {
        for code in ["de", "eno", "ena", "enm", "fr-CA"] {
            let pron = #""ipa": "kɔx", "lang": "\#(code)", "label": "original""#
            #expect(Self.error(Self.line(pron: pron)) == nil, "\(code)")
        }
        #expect(Self.error(Self.line(pron: #""ipa": "kɑtʃ", "lang": "en-US""#)) == nil)
    }

    @Test(arguments: ["x-klingon", "i-klingon", "en-GB-oed", "art-lojban", "zh-min-nan"])
    internal func `D-151 a private-use or grandfathered language is refused`(_ code: String) {
        #expect(
            Self.error(Self.line(pron: #""ipa": "kɔx", "lang": "\#(code)""#))
                == RecordError(field: "prons[0].lang", problem: .malformedLanguage(code)))
    }

    @Test
    internal func `REQ-REC-3 a label that contradicts its language is rejected`() {
        let contradiction = RecordProblem.entry(.labelContradictsLanguage)
        #expect(
            Self.error(Self.line(pron: #""ipa": "kɑtʃ", "label": "original""#))
                == RecordError(field: "prons[0].label", problem: contradiction))
        #expect(
            Self.error(Self.line(pron: #""ipa": "kɔx", "lang": "de", "label": "self""#))
                == RecordError(field: "prons[0].label", problem: contradiction))
        #expect(Self.error(Self.line(pron: #""ipa": "kɔx", "lang": "de""#)) == nil)
    }

    @Test
    internal func `REQ-REC-1 a label other than local, self, or original is rejected`() throws {
        let pron = RecordPronunciation(ipa: "kɑtʃ", label: .common)
        #expect(throws: RecordError(field: "prons[0].label", problem: .labelNotAllowed("common"))) {
            try Record(spelling: "Koch", kind: .word, pronunciations: [pron])
        }
    }

    @Test
    internal func `REQ-IPA-10 an override line keeps the vowel before r`() {
        let marry = Self.line(kind: "word", spelling: "marry", prons: #"[{"ipa": "ˈmæɹi"}]"#)
        #expect(Self.error(marry, isFromOverrideList: true) == nil)
        #expect(
            Self.error(marry)
                == RecordError(field: "prons[0].ipa", problem: .entry(.notStoredForm("ˈmɛɹi"))))
        let local = #"[{"ipa": "ˈmæɹi", "label": "local"}]"#
        #expect(Self.error(Self.line(kind: "word", spelling: "marry", prons: local)) == nil)
    }

    @Test
    internal func `REQ-ENT-3 an override line is reviewed`() {
        let line = Self.line(pron: #""ipa": "kɑtʃ", "reviewed": false"#)
        #expect(Self.error(line) == nil)
        #expect(
            Self.error(line, isFromOverrideList: true)
                == RecordError(field: "prons[0].reviewed", problem: .reviewedFalseInOverride))
    }
}
