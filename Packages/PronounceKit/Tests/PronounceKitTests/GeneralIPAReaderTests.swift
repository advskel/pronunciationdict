import Testing

@testable import PronounceKit

/// Tests of the General IPA reader (`03` §3.1).
internal struct GeneralIPAReaderTests {
    /// Each row of the table of `03` §3.1 that gives one reading, with an example.
    private static let tableRows: [IPAPair] = [
        // `/ /` or `[ ]` around the string: removed.
        IPAPair(input: "/ˈpibədi/", output: "ˈpibədi"),
        IPAPair(input: "[ˈpibədi]", output: "ˈpibədi"),
        // g; r, ɻ: ɡ; ɹ.
        IPAPair(input: "gʊd", output: "ɡʊd"), IPAPair(input: "rɛd", output: "ɹɛd"),
        IPAPair(input: "ɻɛd", output: "ɹɛd"),
        // ː: removed.
        IPAPair(input: "ˈfɑːðɚ", output: "ˈfɑðɚ"),
        // A tie bar; ʧ, ʤ: removed; tʃ, dʒ.
        IPAPair(input: "t͡ʃɪp", output: "tʃɪp"), IPAPair(input: "d͜ʒɑb", output: "dʒɑb"),
        IPAPair(input: "ʧɪp", output: "tʃɪp"), IPAPair(input: "ʤɑb", output: "dʒɑb"),
        // The non-syllabic mark: removed.
        IPAPair(input: "aɪ̯s", output: "aɪs"),
        // l̩ n̩ m̩; ɹ̩: əl ən əm; ɝ if stressed, else ɚ.
        IPAPair(input: "ˈlɪtl̩", output: "ˈlɪtəl"), IPAPair(input: "ˈbʌtn̩", output: "ˈbʌtən"),
        IPAPair(input: "ˈɹɪðm̩", output: "ˈɹɪðəm"), IPAPair(input: "ˈbʌtɹ̩", output: "ˈbʌtɚ"),
        IPAPair(input: "ˈbɹ̩d", output: "bɝd"),
        // ɫ; ʍ, hw: l; w.
        IPAPair(input: "fiɫ", output: "fil"), IPAPair(input: "ʍɪtʃ", output: "wɪtʃ"),
        IPAPair(input: "hwɪtʃ", output: "wɪtʃ"),
        // ɒ: ɑ.
        IPAPair(input: "ˈbɒski", output: "ˈbɑski"),
        // ɜ˞, ɜː: ɝ.
        IPAPair(input: "nɜ˞s", output: "nɝs"), IPAPair(input: "nɜːs", output: "nɝs"),
        // ɪɚ ɛɚ ʊɚ ɔɚ ɑɚ: ɪɹ ɛɹ ʊɹ ɔɹ ɑɹ.
        IPAPair(input: "nɪɚ", output: "nɪɹ"), IPAPair(input: "skwɛɚ", output: "skwɛɹ"),
        IPAPair(input: "tʊɚ", output: "tʊɹ"), IPAPair(input: "nɔɚθ", output: "nɔɹθ"),
        IPAPair(input: "stɑɚt", output: "stɑɹt"),
        // ᵻ, ɨ; ᵿ: ɪ; ʊ.
        IPAPair(input: "ˈɹoʊzᵻz", output: "ˈɹoʊzɪz"), IPAPair(input: "ˈɹoʊzɨz", output: "ˈɹoʊzɪz"),
        IPAPair(input: "fᵿt", output: "fʊt"),
        // x; ʔ: k; removed.
        IPAPair(input: "lɒx", output: "lɑk"), IPAPair(input: "kæʔt", output: "kæt"),
        // `'` and `,` used as stress marks: ˈ and ˌ.
        IPAPair(input: "'pibə,di", output: "ˈpibəˌdi"),
        // `.`: a syllable boundary that keeps t.ʃ, d.ʒ, and ɔ.ɪ apart, and is otherwise dropped.
        IPAPair(input: "ˈkɔɹt.ʃɪp", output: "ˈkɔɹt.ʃɪp"),
        IPAPair(input: "ˈɡʊd.ʒɑb", output: "ˈɡʊd.ʒɑb"),
        IPAPair(input: "ˈdɹɔ.ɪŋ", output: "ˈdɹɔ.ɪŋ"),
        IPAPair(input: "ˈpi.bə.di", output: "ˈpibədi"),
    ]

    /// Reads a string that must give exactly one reading.
    ///
    /// - Parameter text: The string.
    /// - Returns: The reading's stored form.
    /// - Throws: `NotationError` when it cannot be read.
    private static func read(_ text: String) throws -> String {
        let readings = try GeneralIPAReader.readings(of: text)
        #expect(readings.count == 1)
        return readings.first?.text ?? ""
    }

    /// Reads a string into the text of each reading.
    ///
    /// - Parameter text: The string.
    /// - Returns: The readings' stored forms.
    /// - Throws: `NotationError` when it cannot be read.
    private static func readings(_ text: String) throws -> [String] {
        try GeneralIPAReader.readings(of: text).map(\.text)
    }

    /// The error reading a string throws.
    ///
    /// - Parameter text: The string.
    /// - Returns: The error, or nil when it reads.
    private static func error(_ text: String) -> NotationError? {
        do {
            _ = try GeneralIPAReader.readings(of: text)
            return nil
        } catch {
            return error
        }
    }

    @Test
    internal func `REQ-CONV-1 the General IPA row of 03 section 7`() throws {
        #expect(try Self.read("/dɪˈluː.luː/") == "dɪˈlulu")
    }

    @Test(arguments: tableRows)
    internal func `REQ-CONV-1 each row of the table`(_ pair: IPAPair) throws {
        #expect(try Self.read(pair.input) == pair.output)
    }

    @Test
    internal func `REQ-CONV-1 an optional part gives two readings, with first`() throws {
        #expect(try Self.readings("/ˈhʌn(d)ɹəd/") == ["ˈhʌndɹəd", "ˈhʌnɹəd"])
        #expect(try Self.readings("ˈfɑ(ː)ðɚ") == ["ˈfɑðɚ"])
        #expect(try Self.readings("/ˈ(h)wɪtʃ/") == ["wɪtʃ"])
    }

    @Test
    internal func `P-CONV-1 two optional parts give four readings and three are too many`() throws {
        #expect(
            try Self.readings("(ˌ)ʌnˈhʌn(d)ɹəd")
                == ["ˌʌnˈhʌndɹəd", "ˌʌnˈhʌnɹəd", "ʌnˈhʌndɹəd", "ʌnˈhʌnɹəd"])
        #expect(Self.error("(ˌ)ʌnˈhʌn(d)ɹə(d)") == .tooManyReadings(8))
        #expect(KitConstants.mostReadings == 4)
    }

    @Test(arguments: [3, 4, 61, 62, 63, 64, 65, 100])
    internal func `REQ-CONV-1 more optional parts than P-CONV-1 always throw (R1-15)`(
        _ parts: Int
    ) {
        let text = String(repeating: "(ə)", count: parts) + "bɑ"
        let expected = parts < Int.bitWidth - 1 ? 1 << parts : Int.max
        #expect(Self.error(text) == .tooManyReadings(expected))
    }

    @Test
    internal func `REQ-CONV-1 a letter outside the table is named as the source wrote it (R1-17)`()
    {
        #expect(Self.error("ˈçi") == .unreadableSymbol("ç"))
        #expect(Self.error("ˈc\u{0327}i") == .unreadableSymbol("ç"))
        #expect(Self.error("ˈhjuçmən") == .unreadableSymbol("ç"))
        #expect(Self.error("ˈɑɟ\u{0303}") == .unreadableSymbol("ɟ\u{0303}"))
        // A mark on a letter the table holds is named alone, as before.
        #expect(Self.error("ˈp\u{00E9}") == .unreadableSymbol("\u{0301}"))
    }

    @Test
    internal func `REQ-CONV-1 a malformed optional part rejects the string`() {
        #expect(Self.error("ˈhʌn((d))ɹəd") == .malformedOptionalPart)
        #expect(Self.error("ˈhʌn()ɹəd") == .malformedOptionalPart)
        #expect(Self.error("ˈhʌn(dɹəd") == .malformedOptionalPart)
        #expect(Self.error("ˈhʌnd)ɹəd") == .malformedOptionalPart)
    }

    @Test
    internal func `REQ-CONV-1 one reading that fails rejects the string`() {
        #expect(Self.error("(ˈ)ˈpibədi") == .invalid(.twoMarksBeforeOneVowel))
    }

    @Test
    internal func `REQ-CONV-1 delimiters must match at both ends`() throws {
        #expect(Self.error("/ˈpibədi") == .unmatchedDelimiter)
        #expect(Self.error("ˈpibədi/") == .unmatchedDelimiter)
        #expect(Self.error("[ˈpibədi/") == .unmatchedDelimiter)
        #expect(Self.error("ˈpibədi]") == .unmatchedDelimiter)
        #expect(Self.error("/") == .unmatchedDelimiter)
        #expect(Self.error("/ˈfoʊ/ /ˈfɑ/") == .unreadableSymbol("/"))
        #expect(try Self.read("  /ˈpibədi/ ") == "ˈpibədi")
    }

    @Test
    internal func `REQ-CONV-1 rules act on phonemes read greedily`() throws {
        #expect(try Self.read("/ˈfaɪɚ/") == "ˈfaɪɚ")
        #expect(try Self.read("/ˈkɔɪɚ/") == "ˈkɔɪɚ")
        #expect(try Self.read("/ˈnɜːɹs/") == "nɝs")
        #expect(try Self.read("/ˈtʃɪp/") == "tʃɪp")
        #expect(try Self.read("/ˈt.ʃɪp/") == "t.ʃɪp")
        #expect(try Self.read("ˈɪ.ɚ") == "ˈɪɚ")
    }

    @Test
    internal func `REQ-CONV-1 a syllabic r takes a stress mark before it in its word`() throws {
        #expect(try Self.read("ˌb\u{0279}\u{0329}θˈdeɪ") == "ˌbɝθˈdeɪ")
        #expect(try Self.read("ˈwɑtʃɹ̩") == "ˈwɑtʃɚ")
    }

    @Test
    internal func `REQ-CONV-1 a symbol outside the table is rejected and named`() {
        #expect(Self.error("ɐˈbaʊt") == .unreadableSymbol("ɐ"))
        #expect(Self.error("ˈɑ̃ʒ") == .unreadableSymbol("\u{0303}"))
        #expect(Self.error("ˈkeɪk ˈe") == .unreadableSymbol("e"))
        #expect(Self.error("ˈsl̩ s̩") == .unreadableSymbol("\u{0329}"))
        #expect(Self.error("̩ə") == .unreadableSymbol("\u{0329}"))
        #expect(Self.error("ə˞") == .unreadableSymbol("\u{02DE}"))
        // A mark is named before the letter that carries it is read.
        #expect(Self.error("ˈp\u{00E9}") == .unreadableSymbol("\u{0301}"))
    }

    @Test
    internal func `REQ-CONV-1 the reading is normalized`() {
        #expect(Self.error("") == .invalid(.empty))
        #expect(Self.error("ˈpibədiˈ") == .invalid(.markWithoutVowel))
    }

    @Test
    internal func `REQ-IPA-10 the reader keeps the vowel before r when asked`() throws {
        let local = try GeneralIPAReader.readings(of: "/ˈmæɹi/", form: .keepingVowelsBeforeR)
        #expect(local.map(\.text) == ["ˈmæɹi"])
        #expect(try Self.read("/ˈmæɹi/") == "ˈmɛɹi")
    }
}
