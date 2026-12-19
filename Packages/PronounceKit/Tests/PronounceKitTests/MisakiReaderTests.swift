import Testing

@testable import PronounceKit

/// Tests of the Misaki reader (`03` §3.2).
internal struct MisakiReaderTests {
    /// The Misaki rows of the conversion table of `03` §7.
    private static let conversions: [IPAPair] = [
        IPAPair(input: "bˈʌʔn", output: "ˈbʌtən"), IPAPair(input: "pˈibˌɑdi", output: "ˈpiˌbɑdi"),
        IPAPair(input: "ɹˈIɾəɹ", output: "ˈɹaɪtɚ"), IPAPair(input: "stɹˈɔŋ", output: "stɹɔŋ"),
    ]

    /// Each cell of the table of `03` §3.2, with an example.
    private static let tableCells: [IPAPair] = [
        IPAPair(input: "ˈAt", output: "eɪt"), IPAPair(input: "ˈIs", output: "aɪs"),
        IPAPair(input: "ˈOk", output: "oʊk"), IPAPair(input: "ˈWt", output: "aʊt"),
        IPAPair(input: "bˈY", output: "bɔɪ"), IPAPair(input: "ʤˈʌmp", output: "dʒʌmp"),
        IPAPair(input: "ʧˈɪp", output: "tʃɪp"), IPAPair(input: "pˈɪksᵊl", output: "ˈpɪksəl"),
        IPAPair(input: "bˈɑksᵻz", output: "ˈbɑksɪz"), IPAPair(input: "ɐbˈWt", output: "əˈbaʊt"),
        IPAPair(input: "bˈʌɾəɹ", output: "ˈbʌtɚ"), IPAPair(input: "bˈʌTəɹ", output: "ˈbʌtɚ"),
        IPAPair(input: "bˈʌʔn", output: "ˈbʌtən"), IPAPair(input: "ˈæʔləs", output: "ˈætləs"),
        IPAPair(input: "hˈɜɹ", output: "hɝ"), IPAPair(input: "lˈɛTəɹ", output: "ˈlɛtɚ"),
    ]

    /// Reads a string.
    ///
    /// - Parameter text: The string.
    /// - Returns: The stored form.
    /// - Throws: `NotationError` when it cannot be read.
    private static func read(_ text: String) throws -> String {
        try MisakiReader.read(text).text
    }

    /// The error reading a string throws.
    ///
    /// - Parameter text: The string.
    /// - Returns: The error, or nil when it reads.
    private static func error(_ text: String) -> NotationError? {
        do {
            _ = try MisakiReader.read(text)
            return nil
        } catch {
            return error
        }
    }

    @Test(arguments: conversions)
    internal func `REQ-CONV-2 the Misaki rows of 03 section 7`(_ pair: IPAPair) throws {
        #expect(try Self.read(pair.input) == pair.output)
    }

    @Test(arguments: tableCells)
    internal func `REQ-CONV-2 each cell of the table`(_ pair: IPAPair) throws {
        #expect(try Self.read(pair.input) == pair.output)
    }

    @Test
    internal func `A-6 the flap is always read as t`() throws {
        #expect(try Self.read("lˈæɾəɹ") == "ˈlætɚ")
    }

    @Test
    internal func `A-6 the flap symbols are the table's flaps, each read as t (R1-3)`() throws {
        #expect(MisakiReader.flapSymbols == ["ɾ", "T"])
        for flap in MisakiReader.flapSymbols {
            #expect(try Self.read("ˈæ\(flap)") == "æt")
        }
    }

    @Test
    internal func `REQ-CONV-2 the ɜɹ row reads before a stressed vowel (R1-19)`() throws {
        // Without the row, normalizing gives hɝˈɹi: the stress keeps ɹ apart (D-76).
        #expect(try Self.read("hɜɹˈi") == "hɝˈi")
        #expect(try Self.read("ɜɹˈɛ") == "ɝˈɛ")
    }

    @Test
    internal func `REQ-CONV-2 the pair rows give one token (R1-19)`() throws {
        // Normalizing alone turns a written əɹ into the same output, so only the tokens show the
        // əɹ row.
        #expect(try MisakiReader.tokens(of: Array("əɹ".unicodeScalars)) == [.phoneme("ɚ")])
        #expect(try MisakiReader.tokens(of: Array("ɜɹ".unicodeScalars)) == [.phoneme("ɝ")])
        #expect(
            try MisakiReader.tokens(of: Array("ʔn".unicodeScalars))
                == [.phoneme("t"), .phoneme("ə"), .phoneme("n")])
    }

    @Test
    internal func `D-133 h followed by w is w`() throws {
        #expect(try Self.read("nˈOhwˌɛɹ") == "ˈnoʊˌwɛɹ")
        #expect(try Self.read("ˈɛlshwˌɛɹ") == "ˈɛlˌswɛɹ")
        #expect(try Self.read("hwˈIt") == "waɪt")
        #expect(try MisakiReader.tokens(of: Array("hw".unicodeScalars)) == [.phoneme("w")])
        // Only h directly before w: a stress mark between keeps both.
        #expect(try Self.read("hˈwIt") == "hwaɪt")
        #expect(try Self.read("hˈæt") == "hæt")
    }

    @Test
    internal func `REQ-CONV-2 a letter outside the table is named as the source wrote it (R1-17)`()
    {
        #expect(Self.error("ˈçi") == .unreadableSymbol("ç"))
        #expect(Self.error("ˈc\u{0327}i") == .unreadableSymbol("ç"))
        // A mark on a letter the table holds is named alone.
        #expect(Self.error("ˈæ\u{0303}") == .unreadableSymbol("\u{0303}"))
    }

    @Test
    internal func `REQ-CONV-2 a stress mark applies to the next vowel wherever it stands`() throws {
        #expect(try Self.read("ˈpibˌɑdi") == "ˈpiˌbɑdi")
        #expect(try Self.read("pibˌɑdˈi") == "piˌbɑˈdi")
    }

    @Test
    internal func `REQ-CONV-2 each symbol is one phoneme, never joined to the next`() throws {
        #expect(try Self.read("kˈɔɹtʃɪp") == "ˈkɔɹt.ʃɪp")
        #expect(try Self.read("dɹˈɔɪŋ") == "ˈdɹɔ.ɪŋ")
        #expect(try Self.read("ɡˈʊdʒɑb") == "ˈɡʊd.ʒɑb")
    }

    @Test
    internal func `REQ-CONV-2 words are parted by spaces`() throws {
        #expect(try Self.read("dᵻ mˈYn") == "dɪ ˈmɔɪn")
    }

    @Test
    internal func `REQ-CONV-2 British-only symbols reject the string`() {
        #expect(Self.error("ˈaʃ") == .britishOnlySymbol("a"))
        #expect(Self.error("ɡˈQ") == .britishOnlySymbol("Q"))
        #expect(Self.error("ˈɒn") == .britishOnlySymbol("ɒ"))
        #expect(Self.error("ˈɔː") == .britishOnlySymbol("ː"))
    }

    @Test
    internal func `REQ-CONV-2 a symbol outside the table is rejected and named`() {
        #expect(Self.error("lˈɛtɚ") == .unreadableSymbol("ɚ"))
        #expect(Self.error("ˈeɪt") == .unreadableSymbol("e"))
        #expect(Self.error("ˈgʊd") == .unreadableSymbol("g"))
        #expect(Self.error("") == .invalid(.empty))
        #expect(Self.error("ˈst") == .invalid(.markWithoutVowel))
    }

    @Test
    internal func `REQ-IPA-10 the reader keeps the vowel before r when asked`() throws {
        #expect(try MisakiReader.read("mˈæɹi", form: .keepingVowelsBeforeR).text == "ˈmæɹi")
        #expect(try Self.read("mˈæɹi") == "ˈmɛɹi")
    }

    @Test
    internal func `D-261 marks before one vowel count as one, the primary if any is`() throws {
        #expect(try Self.read("dɹˈˌʌk") == "dɹʌk")
        #expect(try Self.read("ɹˈˈA") == "ɹeɪ")
        #expect(try Self.read("wˌˈɑkˌi") == "ˈwɑˌki")
        #expect(try Self.read("ˌkˌæbˈIn") == "ˌkæˈbaɪn")
        // Marks with consonants between them still wait for the same vowel.
        #expect(try Self.read("ˈstˌɹɔŋɡˈɪŋ") == "ˈstɹɔŋˈɡɪŋ")
        // A mark with no vowel after it in its word is still refused (D-79).
        #expect(Self.error("stˈivˈAˈIˈIˈˈˈ") == .invalid(.markWithoutVowel))
    }

    @Test
    internal func `REQ-CONV-2 a mark before consonants applies to the next vowel`() throws {
        #expect(try Self.read("ˈʤɑvəˌskɹɪpt") == "ˈdʒɑvəˌskɹɪpt")
        #expect(try Self.read("ˈkubˌkʌtᵊl") == "ˈkubˌkʌtəl")
    }

    @Test
    internal func `D-261 a one-syllable word of an answer of several is stressed`() throws {
        #expect(try MisakiReader.read(words: ["dˌæd", "ɡɹˌʌn"]).text == "ˈdæd ˈɡɹʌn")
        #expect(try MisakiReader.read(words: ["lɑ", "lɑ"]).text == "ˈlɑ ˈlɑ")
        #expect(try MisakiReader.read(words: ["ʤˈA", "blˈɔɹf"]).text == "ˈdʒeɪ ˈblɔɹf")
        #expect(try MisakiReader.read(words: ["lɑ", "pˈibˌɑdi"]).text == "ˈlɑ ˈpiˌbɑdi")
        // One word keeps the rules of one word: its one syllable has no mark.
        #expect(try MisakiReader.read(words: ["dˌæd"]).text == "dæd")
        // Two syllables without a primary are still refused (D-78).
        #expect(throws: NotationError.self) {
            try MisakiReader.read(words: ["jæki"])
        }
    }

    @Test
    internal func `D-299 a one-word answer with only a secondary stress takes the primary`() throws
    {
        #expect(try MisakiReader.read(words: ["dˌæɡi"]).text == "ˈdæɡi")
        #expect(try MisakiReader.read(words: ["kˌɑnəˌfæks"]).text == "ˈkɑnəˌfæks")
        // A primary already there keeps every secondary as it is.
        #expect(try MisakiReader.read(words: ["ˌæfɹəˈdIdi"]).text == "ˌæfɹəˈdaɪdi")
        // In several words only D-261 applies: a word of two syllables keeps its marks.
        #expect(try MisakiReader.read(words: ["dˌæɡi", "ˈlɑ"]).text == "ˌdæɡi ˈlɑ")
    }
}
