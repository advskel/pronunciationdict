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
        // x; ʔ: k; t before a syllabic n, l, or m, and otherwise removed (D-153).
        IPAPair(input: "lɒx", output: "lɑk"), IPAPair(input: "kæʔt", output: "kæt"),
        IPAPair(input: "/ˈsɝ.ʔn̩/", output: "ˈsɝtən"),
        // o before ɹ: ɔ (D-143).
        IPAPair(input: "/əˈkoɹ.di.ən/", output: "əˈkɔɹdiən"),
        // The nasal mark (D-143).
        IPAPair(input: "/ˈbɛ̃ŋk/", output: "bɛŋk"), IPAPair(input: "ˈɡɹɑ̃", output: "ɡɹɑn"),
        // ˞ after a vowel other than ɜ: ɹ (D-143).
        IPAPair(input: "/t͡ʃɑ˞lz/", output: "tʃɑɹlz"),
        // ‿ and | between words: a space (D-143).
        IPAPair(input: "ˈɡʊd‿ˈbaɪ", output: "ˈɡʊd ˈbaɪ"),
        // ʰ: removed (D-143).
        IPAPair(input: "ˈpʰɪt", output: "pɪt"),
        // (ɹ) or (r) after a vowel: ɹ (D-141).
        IPAPair(input: "/ˈliːvə(ɹ)/", output: "ˈlivɚ"),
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

    @Test(arguments: [7, 8, 61, 62, 63, 64, 65, 100])
    internal func `REQ-CONV-1 more than six optional parts always throw (R1-15)`(_ parts: Int) {
        let text = String(repeating: "(ə)", count: parts) + "bɑ"
        let expected = parts < Int.bitWidth - 1 ? 1 << parts : Int.max
        #expect(Self.error(text) == .tooManyReadings(expected))
    }

    @Test(arguments: [3, 4, 5, 6])
    internal func `D-153 up to six optional parts are read when few readings are distinct`(
        _ parts: Int
    ) throws {
        // Only bɑ is valid: each schwa adds an unstressed syllable (D-78).
        let text = String(repeating: "(ə)", count: parts) + "bɑ"
        #expect(try Self.readings(text) == ["bɑ"])
    }

    @Test
    internal func `D-153 P-CONV-1 counts distinct readings`() throws {
        #expect(try Self.readings("/ˈfɑ(ː)ðɚ(ː)(ː)/") == ["ˈfɑðɚ"])
        #expect(try Self.readings("(ˈ)(ˈ)pi") == ["pi"])
        #expect(Self.error("(ˌ)ʌnˈhʌn(d)ɹə(d)") == .tooManyReadings(8))
        // Four distinct readings of eight, then five of sixteen.
        #expect(try Self.readings("ˈpi(ə)(ə)(ə)").count == 4)
        #expect(Self.error("ˈpi(ə)(ə)(ə)(ə)") == .tooManyReadings(4 + 1))
        // A reading that is not valid is not counted.
        #expect(try Self.readings("(ˌ)ʌnˈhʌn(d)ɹə(ˈ)").count == 4)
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
    internal func `D-153 a reading that fails is left out when another is valid`() throws {
        #expect(try Self.readings("/dɛ(ə)ɹ/") == ["dɛɹ"])
        #expect(try Self.readings("(ˈ)ˈpibədi") == ["ˈpibədi"])
        #expect(try Self.readings("(ɐ)ˈpi") == ["pi"])
    }

    @Test
    internal func `D-153 when no reading is valid the first reading's error is thrown`() {
        #expect(Self.error("(ˈ)ˈpibədiˈ") == .invalid(.twoMarksBeforeOneVowel))
        #expect(Self.error("ˈɐ(ˈ)") == .unreadableSymbol("ɐ"))
    }

    @Test
    internal func `D-153 a glottal stop is t only before a syllabic n, l, or m`() throws {
        #expect(try Self.read("/ˈsɝ.ʔn̩/") == "ˈsɝtən")
        #expect(try Self.read("/ˈbɑʔl̩/") == "ˈbɑtəl")
        #expect(try Self.read("/ˈbɑʔm̩/") == "ˈbɑtəm")
        #expect(try Self.read("/ˈbʌʔn/") == "bʌn")
        #expect(try Self.read("/ʔɑʔ/") == "ɑ")
        #expect(try Self.read("/ˈbʌʔ.n̩/") == "ˈbʌən")
    }

    @Test
    internal func `D-366 a dot keeps apart the sounds of §3.1's own rows and h.w`() throws {
        #expect(try Self.read("/ˈdɹɔ.ɚ/") == "ˈdɹɔɚ")
        #expect(try Self.read("/ˈdɹɔɚ/") == "dɹɔɹ")
        #expect(try Self.read("/ˈɑh.wɑ/") == "ˈɑhwɑ")
        #expect(try Self.read("/ˈɑhwɑ/") == "ˈɑwɑ")
        // Table 2.1 still applies across a dot (D-153).
        #expect(try Self.read("/ˈhiː.ɹoʊ/") == "ˈhɪɹoʊ")
    }

    @Test
    internal func `D-143 o directly before r reads as open o`() throws {
        #expect(try Self.read("/əˈkoɹ.di.ən/") == "əˈkɔɹdiən")
        #expect(try Self.read("/ˈoɹənd͡ʒ/") == "ˈɔɹəndʒ")
        #expect(try Self.read("/ˈfoːr/") == "fɔɹ")
        #expect(try Self.read("/ˈkoʊ/") == "koʊ")
        #expect(Self.error("/ˈko/") == .unreadableSymbol("o"))
        #expect(Self.error("/ˈko.ɹə/") == .unreadableSymbol("o"))
    }

    @Test
    internal func `D-143 the nasal mark`() throws {
        // Dropped before m, n, or ŋ, past a dot or a stress mark but not a space.
        #expect(try Self.read("/ˈbɛ̃ŋk/") == "bɛŋk")
        #expect(try Self.read("/ˈkɔ̃m/") == "kɔm")
        #expect(try Self.read("/ɑ̃.ˈnɑ/") == "ɑˈnɑ")
        // Elsewhere ɑ̃ and ɒ̃ are ɑn, and æ̃ is æn.
        #expect(try Self.read("/ˈɑ̃ʒ/") == "ɑnʒ")
        #expect(try Self.read("/ˈɡɹɒ̃/") == "ɡɹɑn")
        #expect(try Self.read("/ˈfæ̃/") == "fæn")
        #expect(try Self.read("/ˈɡɹɑ̃ ˈnɑ/") == "ˈɡɹɑn ˈnɑ")
        // Any other nasal vowel is refused, and named with its mark.
        #expect(Self.error("/ˈvɛ̃/") == .unreadableSymbol("ɛ\u{0303}"))
        #expect(Self.error("/ˈbõ/") == .unreadableSymbol("õ"))
        #expect(Self.error("/ˈɑñ/") == .unreadableSymbol("ñ"))
        #expect(Self.error("/\u{0303}ɑ/") == .unreadableSymbol("\u{0303}"))
    }

    @Test
    internal func `D-143 a linking mark or a bar between words is a space`() throws {
        #expect(try Self.read("ˈɡʊd‿ˈbaɪ") == "ˈɡʊd ˈbaɪ")
        #expect(try Self.read("/ˈɡʊd | ˈbaɪ/") == "ˈɡʊd ˈbaɪ")
        #expect(try Self.read("/ˈɡʊd|ˈbaɪ/") == "ˈɡʊd ˈbaɪ")
    }

    @Test
    internal func `D-143 the aspiration mark is removed`() throws {
        #expect(try Self.read("/ˈpʰɪt/") == "pɪt")
        #expect(try Self.read("/kʰəˈtʰæ/") == "kəˈtæ")
    }

    @Test
    internal func `D-143 the rhotic hook after a vowel other than ɜ is r`() throws {
        #expect(try Self.read("/t͡ʃɑ˞lz/") == "tʃɑɹlz")
        #expect(try Self.read("/ˈbʌtə˞/") == "ˈbʌtɚ")
        #expect(try Self.read("/nɜ˞s/") == "nɝs")
        #expect(try Self.read("/ˈfo˞/") == "fɔɹ")
        #expect(Self.error("/ˈs˞ɑ/") == .unreadableSymbol("\u{02DE}"))
    }

    @Test
    internal func `D-143 two transcriptions joined by a tilde are each read`() throws {
        #expect(try Self.readings("/ˈɑ.θɚ/ ~ /ˈɒ.θɚ/") == ["ˈɑθɚ"])
        #expect(try Self.readings("/ˈiðɚ/ ~ /ˈaɪðɚ/") == ["ˈiðɚ", "ˈaɪðɚ"])
        #expect(try Self.readings("/ˈiðɚ/~/ˈaɪðɚ/") == ["ˈiðɚ", "ˈaɪðɚ"])
        #expect(try Self.readings("ˈiðɚ ~ ˈaɪðɚ ~ ˈiðɚ") == ["ˈiðɚ", "ˈaɪðɚ"])
        // One that cannot be read is left out when the other can (D-153).
        #expect(try Self.readings("/ˈiðɚ/ ~ /ˈɐðɚ/") == ["ˈiðɚ"])
        #expect(Self.error("/ˈɐðɚ/ ~ /ˈʉðɚ/") == .unreadableSymbol("ɐ"))
        // Each is a string of its own for delimiters and for P-CONV-1.
        #expect(Self.error("/ˈiðɚ/ ~ /ˈaɪðɚ") == .unmatchedDelimiter)
        #expect(try Self.readings("(ˌ)ʌnˈhʌn(d)ɹəd ~ (ˌ)ʌnˈhʌn(d)ɹə").count == 4 + 4)
    }

    @Test
    internal func `D-141 an optional r after a vowel is r`() throws {
        #expect(try Self.readings("/ˈliːvə(ɹ)/") == ["ˈlivɚ"])
        #expect(try Self.readings("/ˈkɑː(r)/") == ["kɑɹ"])
        #expect(try Self.readings("/ˈfaɪ̯(ɹ)/") == ["ˈfaɪɚ"])
        #expect(try Self.readings("/ˈfɔː(ɹ)/") == ["fɔɹ"])
        // After a consonant, or after another optional part, it stays optional.
        #expect(try Self.readings("/ˈsɛk.(ɹ)əˌtɛɹ.i/") == ["ˈsɛkɹəˌtɛɹi", "ˈsɛkəˌtɛɹi"])
        #expect(try Self.readings("/ˈkæ(ə)(ɹ)t/").count > 1)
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
        #expect(Self.error("ˈkeɪk ˈe") == .unreadableSymbol("e"))
        #expect(Self.error("ˈsl̩ s̩") == .unreadableSymbol("\u{0329}"))
        #expect(Self.error("̩ə") == .unreadableSymbol("\u{0329}"))
        #expect(Self.error("ˈs˞") == .unreadableSymbol("\u{02DE}"))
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
