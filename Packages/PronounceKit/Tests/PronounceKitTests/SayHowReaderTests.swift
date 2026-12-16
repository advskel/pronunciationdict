import Testing

@testable import PronounceKit

/// Tests of `SayHowReader` (`03` §3.6), on respellings from the saved page.
internal struct SayHowReaderTests {
    /// Each spelling of its table, with a respelling that uses it.
    private static let tableCells: [IPAPair] = [
        IPAPair(input: "BĀT", output: "beɪt"), IPAPair(input: "BÄT", output: "bɑt"),
        IPAPair(input: "BAT", output: "bæt"), IPAPair(input: "BÂR", output: "bɛɹ"),
        IPAPair(input: "BĒT", output: "bit"), IPAPair(input: "BET", output: "bɛt"),
        IPAPair(input: "BĪT", output: "baɪt"), IPAPair(input: "BIT", output: "bɪt"),
        IPAPair(input: "BŌT", output: "boʊt"), IPAPair(input: "BOT", output: "bɑt"),
        IPAPair(input: "BÔT", output: "bɔt"), IPAPair(input: "BOOT", output: "but"),
        IPAPair(input: "BÜK", output: "bʊk"), IPAPair(input: "BUT", output: "bʌt"),
        IPAPair(input: "BÛRN", output: "bɝn"), IPAPair(input: "BYOOT", output: "bjut"),
        IPAPair(input: "SĒ-səl", output: "ˈsisəl"), IPAPair(input: "LĀT-ər", output: "ˈleɪtɚ"),
        IPAPair(input: "CHIN", output: "tʃɪn"), IPAPair(input: "JIN", output: "dʒɪn"),
        IPAPair(input: "BÄKH", output: "bɑk"), IPAPair(input: "BOI", output: "bɔɪ"),
        IPAPair(input: "BOUT", output: "baʊt"), IPAPair(input: "SHIN", output: "ʃɪn"),
        IPAPair(input: "ZHÄN", output: "ʒɑn"), IPAPair(input: "THIN", output: "θɪn"),
        IPAPair(input: "SING", output: "sɪŋ"), IPAPair(input: "GĀT", output: "ɡeɪt"),
        IPAPair(input: "YES", output: "jɛs"), IPAPair(input: "RĀT", output: "ɹeɪt"),
    ]

    /// Reads a respelling.
    ///
    /// - Parameter text: The respelling.
    /// - Returns: The stored form.
    /// - Throws: `NotationError` when it cannot be read.
    private static func read(_ text: String) throws -> String {
        try SayHowReader.read(text).text
    }

    /// The error reading a respelling throws.
    ///
    /// - Parameter text: The respelling.
    /// - Returns: The error, or nil when it reads.
    private static func error(_ text: String) -> NotationError? {
        do {
            _ = try SayHowReader.read(text)
            return nil
        } catch {
            return error
        }
    }

    @Test(arguments: tableCells)
    internal func `REQ-CONV-6 each spelling of the Say How? table`(_ pair: IPAPair) throws {
        #expect(try Self.read(pair.input) == pair.output)
    }

    @Test
    internal func `REQ-CONV-6 other consonant letters are themselves`() throws {
        #expect(try Self.read("PĒ-bod-ē") == "ˈpibɑdi")
        #expect(try Self.read("VÄLZ") == "vɑlz")
    }

    @Test
    internal func `REQ-CONV-6 names of several words keep each word's stress`() throws {
        #expect(try Self.read("KĒ LOOK") == "ˈki ˈluk")
        #expect(try Self.read("lā-ō-NĒD ä-BÄL-kēn") == "leɪoʊˈnid ɑˈbɑlkin")
    }

    @Test
    internal func `REQ-CONV-6 a bracketed sound rejects the respelling`() {
        #expect(Self.error("zhä-[N] doo-ZHÄR-dä") == .unreadableSymbol("["))
        #expect(Self.error("MÔR-GA[N]") == .unreadableSymbol("["))
    }

    @Test
    internal func `REQ-CONV-6 a foreign vowel rejects the respelling`() {
        // Say How? writes German ö as û without r (Goethe GÛ-tə).
        #expect(Self.error("GÛ-tə") == .unreadableSymbol("û"))
    }

    @Test
    internal func `D-174 x is ks and c is k`() throws {
        #expect(try Self.read("OX") == "ɑks")
        #expect(try Self.read("DOC-tə-rō") == "ˈdɑktəɹoʊ")
    }

    @Test
    internal func `D-174 the look-alike schwas read as schwa`() throws {
        #expect(try Self.read("TĀ t\u{01DD}l") == "ˈteɪ təl")
        #expect(try Self.read("SIN-\u{04D9}-mə") == "ˈsɪnəmə")
    }

    @Test
    internal func `D-174 a consonant written twice is one`() throws {
        #expect(try Self.read("JEFF") == "dʒɛf")
        #expect(try Self.read("mə-LAL-lē") == "məˈlæli")
        #expect(try Self.read("RŌK-kä") == "ˈɹoʊkɑ")
    }

    @Test
    internal func `D-174 tch is one affricate`() throws {
        #expect(try Self.read("KOTCH") == "kɑtʃ")
    }

    @Test
    internal func `D-174 n before k in one syllable is ŋ`() throws {
        #expect(try Self.read("BLANK") == "blæŋk")
        // Across a hyphen the n stays.
        #expect(try Self.read("bôr-ə-SEN-kō") == "bɔɹəˈsɛnkoʊ")
    }

    @Test
    internal func `D-174 several capitalized syllables are each a primary stress`() throws {
        #expect(try Self.read("GÔR-bä-CHOF") == "ˈɡɔɹbɑˈtʃɑf")
    }

    @Test
    internal func `D-175 hw is w`() throws {
        #expect(try Self.read("HWÄN") == "wɑn")
        #expect(try Self.read("ē-HWĀ-lōs") == "iˈweɪloʊs")
    }

    @Test
    internal func `REQ-CONV-6 a mixed-case syllable rejects the respelling`() {
        #expect(Self.error("SHĀf-ər") == .mixedCaseSyllable("SHĀf"))
    }

    @Test
    internal func `REQ-CONV-6 an empty syllable rejects the respelling`() {
        #expect(Self.error("AR-ə- nou") == .emptySyllable)
        #expect(Self.error("-VON") == .emptySyllable)
    }

    @Test
    internal func `REQ-CONV-6 a word of several syllables needs a stressed one`() {
        #expect(Self.error("ä-və-nä") == .invalid(.noPrimaryStress))
    }
    @Test
    internal func `REQ-CONV-6 the rows marked D and R are rejected too (R2-22)`() {
        #expect(Self.error("BÄ[D]") == .unreadableSymbol("["))
        #expect(Self.error("PA-[R]Ē") == .unreadableSymbol("["))
    }

    @Test
    internal func `D-197 two vowels in one syllable reject the respelling`() {
        #expect(Self.error("SHAUN") == .unreadableSyllable("SHAUN"))
        #expect(Self.error("KLAUS FYOOKS") == .unreadableSyllable("KLAUS"))
        #expect(Self.error("LEE-sə") == .unreadableSyllable("LEE"))
    }

    @Test
    internal func `D-197 wh and q reject the respelling`() {
        #expect(Self.error("WHĪS") == .unreadableSyllable("WHĪS"))
        #expect(Self.error("QĀ-tär") == .unreadableSymbol("q"))
        // x is a listed spelling (D-174).
        #expect(Self.error("OX") == nil)
    }
}
