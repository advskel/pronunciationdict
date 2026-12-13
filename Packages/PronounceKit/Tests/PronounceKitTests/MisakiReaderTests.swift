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
}
