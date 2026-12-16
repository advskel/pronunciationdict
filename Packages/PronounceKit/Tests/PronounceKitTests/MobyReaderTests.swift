import Testing

@testable import PronounceKit

/// Tests of the Moby reader (`03` §3.5, D-179), on lines of Moby's file.
internal struct MobyReaderTests {
    /// Each vowel row of `03` §3.5, with a pronunciation that uses it.
    private static let vowels: [IPAPair] = [
        IPAPair(input: "b/&/t", output: "bæt"), IPAPair(input: "b/(@)/r", output: "bɛɹ"),
        IPAPair(input: "b/A/t", output: "bɑt"), IPAPair(input: "b/eI/t", output: "beɪt"),
        IPAPair(input: "b/E/t", output: "bɛt"), IPAPair(input: "b/i/t", output: "bit"),
        IPAPair(input: "b/I/t", output: "bɪt"), IPAPair(input: "b/aI/t", output: "baɪt"),
        IPAPair(input: "b/Oi/", output: "bɔɪ"), IPAPair(input: "b/AU/t", output: "baʊt"),
        IPAPair(input: "b/O/t", output: "bɔt"), IPAPair(input: "b/oU/t", output: "boʊt"),
        IPAPair(input: "b/u/t", output: "but"), IPAPair(input: "b/U/k", output: "bʊk"),
        IPAPair(input: "/@/'b/&/d/-/n", output: "əˈbædən"),
        IPAPair(input: "/@/'b/ju/z", output: "əˈbjuz"),
    ]

    /// Each consonant row of `03` §3.5, with a pronunciation that uses it.
    private static let consonants: [IPAPair] = [
        IPAPair(input: "/tS//I/n", output: "tʃɪn"), IPAPair(input: "/dZ//I/n", output: "dʒɪn"),
        IPAPair(input: "/S//I/n", output: "ʃɪn"), IPAPair(input: "'m/E//Z//@/r", output: "ˈmɛʒɚ"),
        IPAPair(input: "/T//I/n", output: "θɪn"), IPAPair(input: "/D//E/n", output: "ðɛn"),
        IPAPair(input: "s/I//N/", output: "sɪŋ"), IPAPair(input: "/hw//aI/t", output: "waɪt"),
        IPAPair(input: "/j//E/s", output: "jɛs"), IPAPair(input: "/z//I/p", output: "zɪp"),
        IPAPair(input: "b/A//x/", output: "bɑk"), IPAPair(input: "g/E/t", output: "ɡɛt"),
        IPAPair(input: "r/E/d", output: "ɹɛd"),
    ]

    /// Reads a pronunciation.
    ///
    /// - Parameter text: The pronunciation.
    /// - Returns: The stored form.
    /// - Throws: `NotationError` when it cannot be read.
    private static func read(_ text: String) throws -> String {
        try MobyReader.read(text).text
    }

    /// The error reading a pronunciation throws.
    ///
    /// - Parameter text: The pronunciation.
    /// - Returns: The error, or nil when it reads.
    private static func error(_ text: String) -> NotationError? {
        do {
            _ = try MobyReader.read(text)
            return nil
        } catch {
            return error
        }
    }

    @Test(arguments: vowels)
    internal func `REQ-CONV-5 each vowel row`(_ pair: IPAPair) throws {
        #expect(try Self.read(pair.input) == pair.output)
    }

    @Test(arguments: consonants)
    internal func `REQ-CONV-5 each consonant row`(_ pair: IPAPair) throws {
        #expect(try Self.read(pair.input) == pair.output)
    }

    @Test
    internal func `REQ-CONV-5 bare consonant letters are themselves`() throws {
        #expect(try Self.read("'b/A/dfh/@/klm/@/npstv/@/wz") == "ˈbɑdfhəklmənpstvəwz")
    }

    @Test
    internal func `REQ-CONV-5 schwa and r-colored schwa follow the stress`() throws {
        #expect(try Self.read("'k/@/lv/@/rt") == "ˈkʌlvɚt")
        #expect(try Self.read("/@/'b/@/v") == "əˈbʌv")
        #expect(try Self.read("'p/[@]/rs/@/n") == "ˈpɝsən")
        #expect(try Self.read("/@/'s/[@]/rb/I/t") == "əˈsɝbɪt")
        #expect(try Self.read("b/[@]/r'n/I/t") == "bɚˈnɪt")
    }

    @Test
    internal func `D-179 every slashed symbol has its own pair of slashes`() throws {
        #expect(try Self.read("/@/'n/eI//S//@/n") == "əˈneɪʃən")
        #expect(try Self.read("'/A//A/") == "ˈɑɑ")
    }

    @Test
    internal func `D-179 oi is written between doubled slashes`() throws {
        #expect(try Self.read("'/&/lb//Oi//n") == "ˈælbɔɪn")
        #expect(try Self.read("'/&/bs/I/n/T/_//Oi//l") == "ˈæbsɪnθ ɔɪl")
    }

    @Test
    internal func `D-179 a phrase with no mark stresses its one-syllable words`() throws {
        #expect(try Self.read("b/&/s_h/O/rn") == "ˈbæs ˈhɔɹn")
        // A phrase with a mark keeps what it gives.
        #expect(try Self.read("f/aI/v_'sp/A/t/I/d") == "faɪv ˈspɑtɪd")
        // A word of one syllable alone takes no mark (REQ-IPA-5).
        #expect(try Self.read("b/&/s") == "bæs")
    }

    @Test
    internal func `REQ-CONV-5 a foreign sound rejects the row`() {
        #expect(Self.error("Ab/eI/'lAR") == .unreadableSymbol("A"))
        #expect(Self.error("k/u/'/S//y/") == .unreadableSymbol("/y/"))
        #expect(Self.error("'tr/E/b\u{00E6}l") == .unreadableSymbol("\u{00E6}"))
    }

    @Test
    internal func `D-78 a word of several syllables without a primary stress is rejected`() {
        #expect(Self.error("/&/b/i/") == .invalid(.noPrimaryStress))
    }
}
