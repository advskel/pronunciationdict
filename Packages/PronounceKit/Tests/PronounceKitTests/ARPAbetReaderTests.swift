import Testing

@testable import PronounceKit

/// Tests of the ARPAbet reader (`03` §3.3).
internal struct ARPAbetReaderTests {
    /// The ARPAbet rows of the conversion table of `03` §7.
    private static let conversions: [IPAPair] = [
        IPAPair(input: "ER0 AY1 V", output: "əˈɹaɪv"),
        IPAPair(input: "K AE1 R IY0", output: "ˈkɛɹi"),
        IPAPair(input: "F AY1 R", output: "ˈfaɪɚ"),
        IPAPair(input: "HH IY1 R OW0", output: "ˈhɪɹoʊ"),
        IPAPair(input: "K AO1 CH", output: "kɔtʃ"),
    ]

    /// Each vowel, stressed, between b and t, with the IPA it reads as.
    private static let vowels: [IPAPair] = [
        IPAPair(input: "AA", output: "ɑ"), IPAPair(input: "AE", output: "æ"),
        IPAPair(input: "AH", output: "ʌ"), IPAPair(input: "AO", output: "ɔ"),
        IPAPair(input: "AW", output: "aʊ"), IPAPair(input: "AY", output: "aɪ"),
        IPAPair(input: "EH", output: "ɛ"), IPAPair(input: "ER", output: "ɝ"),
        IPAPair(input: "EY", output: "eɪ"), IPAPair(input: "IH", output: "ɪ"),
        IPAPair(input: "IY", output: "i"), IPAPair(input: "OW", output: "oʊ"),
        IPAPair(input: "OY", output: "ɔɪ"), IPAPair(input: "UH", output: "ʊ"),
        IPAPair(input: "UW", output: "u"),
    ]

    /// Each consonant, after ɑ, with the IPA it reads as.
    private static let consonants: [IPAPair] = [
        IPAPair(input: "B", output: "b"), IPAPair(input: "CH", output: "tʃ"),
        IPAPair(input: "D", output: "d"), IPAPair(input: "DH", output: "ð"),
        IPAPair(input: "F", output: "f"), IPAPair(input: "G", output: "ɡ"),
        IPAPair(input: "HH", output: "h"), IPAPair(input: "JH", output: "dʒ"),
        IPAPair(input: "K", output: "k"), IPAPair(input: "L", output: "l"),
        IPAPair(input: "M", output: "m"), IPAPair(input: "N", output: "n"),
        IPAPair(input: "NG", output: "ŋ"), IPAPair(input: "P", output: "p"),
        IPAPair(input: "R", output: "ɹ"), IPAPair(input: "S", output: "s"),
        IPAPair(input: "SH", output: "ʃ"), IPAPair(input: "T", output: "t"),
        IPAPair(input: "TH", output: "θ"), IPAPair(input: "V", output: "v"),
        IPAPair(input: "W", output: "w"), IPAPair(input: "Y", output: "j"),
        IPAPair(input: "Z", output: "z"), IPAPair(input: "ZH", output: "ʒ"),
    ]

    /// Reads a string.
    ///
    /// - Parameter text: The string.
    /// - Returns: The stored form.
    /// - Throws: `NotationError` when it cannot be read.
    private static func read(_ text: String) throws -> String {
        try ARPAbetReader.read(text).text
    }

    /// The error reading a string throws.
    ///
    /// - Parameter text: The string.
    /// - Returns: The error, or nil when it reads.
    private static func error(_ text: String) -> NotationError? {
        do {
            _ = try ARPAbetReader.read(text)
            return nil
        } catch {
            return error
        }
    }

    @Test(arguments: conversions)
    internal func `REQ-CONV-3 the ARPAbet rows of 03 section 7`(_ pair: IPAPair) throws {
        #expect(try Self.read(pair.input) == pair.output)
    }

    @Test(arguments: vowels)
    internal func `REQ-CONV-3 each vowel`(_ pair: IPAPair) throws {
        #expect(try Self.read("B \(pair.input)1 T") == "b\(pair.output)t")
    }

    @Test(arguments: consonants)
    internal func `REQ-CONV-3 each consonant`(_ pair: IPAPair) throws {
        #expect(try Self.read("AA1 \(pair.input)") == "ɑ\(pair.output)")
    }

    @Test
    internal func `REQ-CONV-3 AX, AXR, and the unstressed AH and ER`() throws {
        #expect(try Self.read("B AX T") == "bət")
        #expect(try Self.read("B AXR T") == "bɚt")
        #expect(try Self.read("AH1 B AH0") == "ˈʌbə")
        #expect(try Self.read("ER1 B ER0") == "ˈɝbɚ")
        // "0 or none is unstressed".
        #expect(try Self.read("AH1 B AH") == "ˈʌbə")
        #expect(try Self.read("ER1 B ER") == "ˈɝbɚ")
    }

    @Test
    internal func `REQ-CONV-3 stress digits give the marks`() throws {
        #expect(try Self.read("AA1 B AA0") == "ˈɑbɑ")
        #expect(try Self.read("AA2 B AA1") == "ˌɑˈbɑ")
        #expect(try Self.read("AA1 B AA") == "ˈɑbɑ")
        #expect(Self.error("AA2 B AA0") == .invalid(.noPrimaryStress))
    }

    @Test
    internal func `REQ-CONV-3 separate phonemes stay apart`() throws {
        #expect(try Self.read("K AO1 R T SH IH0 P") == "ˈkɔɹt.ʃɪp")
        #expect(try Self.read("D R AO1 IH0 NG") == "ˈdɹɔ.ɪŋ")
    }

    @Test
    internal func `REQ-CONV-3 a token outside the table is rejected and named`() {
        #expect(Self.error("K AA3 T") == .unreadableSymbol("AA3"))
        #expect(Self.error("K1 AA1 T") == .unreadableSymbol("K1"))
        #expect(Self.error("k aa1 t") == .unreadableSymbol("k"))
        #expect(Self.error("DX AA1") == .unreadableSymbol("DX"))
        #expect(Self.error("") == .invalid(.empty))
        #expect(Self.error("K T") == .invalid(.wordWithoutVowel))
    }

    @Test
    internal func `D-133 HH followed by W is w`() throws {
        #expect(try Self.read("HH W AY1") == "waɪ")
        #expect(try Self.read("S AH1 M HH W AH1 T") == "ˈsʌmˈwʌt")
        #expect(try Self.read("EH1 L S HH W EH2 R") == "ˈɛlˌswɛɹ")
        // HH stays before anything else, and W HH is not the pair.
        #expect(try Self.read("HH AY1") == "haɪ")
        #expect(try Self.read("W AY1 HH") == "waɪh")
        #expect(Self.error("HH W") == .invalid(.wordWithoutVowel))
    }

    @Test
    internal func `REQ-IPA-10 the reader keeps the vowel before r when asked`() throws {
        #expect(try ARPAbetReader.read("M AE1 R IY0", form: .keepingVowelsBeforeR).text == "ˈmæɹi")
    }
}
