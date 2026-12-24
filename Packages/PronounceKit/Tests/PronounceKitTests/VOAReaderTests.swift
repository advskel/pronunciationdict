import Testing

@testable import PronounceKit

/// Tests of the VOA reader (`03` §3.6, D-173), on respellings from the saved pages.
internal struct VOAReaderTests {
    /// Each spelling of `03` §3.6's VOA table, with a respelling that uses it.
    private static let tableCells: [IPAPair] = [
        IPAPair(input: "BAHT", output: "bɑt"), IPAPair(input: "BEHT", output: "bɛt"),
        IPAPair(input: "BIHT", output: "bɪt"), IPAPair(input: "BAYT", output: "beɪt"),
        IPAPair(input: "BEET", output: "bit"), IPAPair(input: "B-EYE-T", output: "baɪt"),
        IPAPair(input: "BOHT", output: "boʊt"), IPAPair(input: "BYOOT", output: "bjut"),
        IPAPair(input: "BAAT", output: "bæt"), IPAPair(input: "BOOT", output: "but"),
        IPAPair(input: "BOY", output: "bɔɪ"), IPAPair(input: "BOWT", output: "baʊt"),
        IPAPair(input: "BAWT", output: "bɔt"), IPAPair(input: "BAHSS", output: "bɑs"),
        IPAPair(input: "ZHAHN", output: "ʒɑn"), IPAPair(input: "SHAHN", output: "ʃɑn"),
        IPAPair(input: "CHAHN", output: "tʃɑn"), IPAPair(input: "JAHN", output: "dʒɑn"),
        IPAPair(input: "THAHN", output: "θɑn"), IPAPair(input: "SAHNG", output: "sɑŋ"),
    ]

    /// Each row D-173 adds, with a respelling that uses it.
    private static let addedRows: [IPAPair] = [
        IPAPair(input: "A-gihl", output: "ˈeɪɡɪl"), IPAPair(input: "LOO-EEE", output: "ˈluˈi"),
        IPAPair(input: "BAAH-ter", output: "ˈbætɚ"), IPAPair(input: "BLIHKSSS", output: "blɪks"),
        IPAPair(input: "KOW", output: "kaʊ"), IPAPair(input: "ghee-LAHD", output: "ɡiˈlɑd"),
        IPAPair(input: "KHAH-lehd", output: "ˈkɑlɛd"), IPAPair(input: "MACK", output: "mæk"),
        IPAPair(input: "pee-AIR", output: "piˈɛɹ"), IPAPair(input: "HER", output: "hɝ"),
        IPAPair(input: "TAH-her", output: "ˈtɑhɚ"), IPAPair(input: "ERR-nehst", output: "ˈɝnɛst"),
        IPAPair(input: "sir-GAY", output: "sɚˈɡeɪ"), IPAPair(input: "FUR", output: "fɝ"),
        IPAPair(input: "HOR-hay", output: "ˈhɔɹheɪ"), IPAPair(input: "MARK", output: "mɑɹk"),
        IPAPair(input: "SAM", output: "sæm"), IPAPair(input: "SHELL", output: "ʃɛl"),
        IPAPair(input: "SING", output: "sɪŋ"), IPAPair(input: "DON", output: "dɑn"),
        IPAPair(input: "FUNG", output: "fʌŋ"), IPAPair(input: "MO-sahn", output: "ˈmoʊsɑn"),
    ]

    /// Reads a respelling.
    ///
    /// - Parameter text: The respelling.
    /// - Returns: The stored form.
    /// - Throws: `NotationError` when it cannot be read.
    private static func read(_ text: String) throws -> String {
        try VOAReader.read(text).text
    }

    /// The error reading a respelling throws.
    ///
    /// - Parameter text: The respelling.
    /// - Returns: The error, or nil when it reads.
    private static func error(_ text: String) -> NotationError? {
        do {
            _ = try VOAReader.read(text)
            return nil
        } catch {
            return error
        }
    }

    @Test(arguments: tableCells)
    internal func `REQ-CONV-6 each spelling of the VOA table`(_ pair: IPAPair) throws {
        #expect(try Self.read(pair.input) == pair.output)
    }

    @Test(arguments: addedRows)
    internal func `D-173 each row added from VOA's pages`(_ pair: IPAPair) throws {
        #expect(try Self.read(pair.input) == pair.output)
    }

    @Test
    internal func `REQ-CONV-6 uh is ʌ stressed and ə unstressed`() throws {
        #expect(try Self.read("MUH-sah") == "ˈmʌsɑ")
        #expect(try Self.read("muh-SAH") == "məˈsɑ")
        // D-173: a closed u reads as uh does.
        #expect(try Self.read("BUN-tuhm") == "ˈbʌntəm")
        #expect(try Self.read("bun-TAHM") == "bənˈtɑm")
    }

    @Test
    internal func `D-455 an h after a vowel spelled without one is silent (R7-25)`() throws {
        #expect(try Self.read("OOH-tahr prah-DEHSH") == "ˈutɑɹ pɹɑˈdɛʃ")
        #expect(try Self.read("RAH-berht") == "ˈɹɑbɚt")
        #expect(try Self.read("OWHD-sohn") == "ˈaʊdsoʊn")
        #expect(try Self.read("blawh-DAA") == "blɔˈdæ")
        #expect(try Self.read("arh-deh-BIH") == "ɑɹdɛˈbɪ")
        // VOA's own key page has aah; a second h after a vowel that has one is a sound; and an h
        // that begins a syllable is one too.
        #expect(try Self.read("BAAH-ter") == "ˈbætɚ")
        #expect(try Self.read("FAHHD") == "fɑhd")
        #expect(try Self.read("TAW-heed") == "ˈtɔhid")
    }

    @Test
    internal func `REQ-CONV-6 a whole name reads word by word`() throws {
        #expect(try Self.read("fehr-HAHT ah-BAHSS") == "fɛɹˈhɑt ɑˈbɑs")
    }

    @Test
    internal func `D-366 a hyphen between spaces is a hyphen inside a word`() throws {
        #expect(VOAReader.closingSpacedHyphens("SHAHRL duh - GOHL") == "SHAHRL duh-GOHL")
        #expect(
            VOAReader.closingSpacedHyphens("roe - DREE - go doo - TARE - tay")
                == "roe-DREE-go doo-TARE-tay")
        #expect(try Self.read("SHAHRL duh - GOHL") == "ˈʃɑɹl dəˈɡoʊl")
        #expect(try Self.read("fehr - HAHT ah - BAHSS") == "fɛɹˈhɑt ɑˈbɑs")
        // A respelling without one is unchanged, and a hyphen at either end still has an empty
        // syllable.
        #expect(VOAReader.closingSpacedHyphens("fehr-HAHT ah-BAHSS") == "fehr-HAHT ah-BAHSS")
        #expect(Self.error("GOHL -") == .emptySyllable)
        #expect(Self.error("- GOHL") == .emptySyllable)
    }

    @Test
    internal func `REQ-CONV-6 a syllable that does not parse rejects the row`() {
        #expect(Self.error("KLOHD (BEH)") == .unreadableSymbol("("))
        #expect(Self.error("GOLD-ee") == nil)
        #expect(Self.error("ROSE") == .unreadableSymbol("e"))
        #expect(Self.error("FEW") == .unreadableSymbol("e"))
        #expect(Self.error("BAHX") == .unreadableSymbol("x"))
    }

    @Test
    internal func `D-174 a consonant written twice is one`() throws {
        #expect(try Self.read("an-NEE-bahl") == "æˈnibɑl")
        #expect(try Self.read("YAH-seer-ree") == "ˈjɑsɪɹi")
    }

    @Test
    internal func `D-174 a capitalized syllable without a vowel adds no stress`() throws {
        #expect(try Self.read("T-ERR-K") == "tɝk")
    }

    @Test
    internal func `D-174 n before k in one syllable is ŋ`() throws {
        #expect(try Self.read("BAHNK") == "bɑŋk")
    }

    @Test
    internal func `D-175 hw is w`() throws {
        #expect(try Self.read("HWAHN") == "wɑn")
    }

    @Test
    internal func `REQ-CONV-6 VOA's new mixed-case style is rejected`() {
        #expect(Self.error("Zoo-ZAN-uh") == .mixedCaseSyllable("Zoo"))
    }
    @Test
    internal func `REQ-CONV-6 c is k and tch is one affricate (R2-22)`() throws {
        #expect(try Self.read("CAHR-lohs") == "ˈkɑɹloʊs")
        #expect(try Self.read("KEHTCH-up") == "ˈkɛtʃəp")
    }

    @Test
    internal func `D-197 a syllable that reads as no English syllable rejects the row`() {
        #expect(Self.error("who-lee-AHN kas-troh") == .unreadableSyllable("who"))
        #expect(Self.error("SHEHNG WHY-CHUHNG") == .unreadableSyllable("WHY"))
        #expect(Self.error("shh-pee-GOON") == .unreadableSyllable("shh"))
    }

    @Test
    internal func `D-197 x and q outside a listed spelling reject the row`() {
        #expect(Self.error("BAHX") == .unreadableSymbol("x"))
        #expect(Self.error("QAH-tahr") == .unreadableSymbol("q"))
    }

    @Test
    internal func `D-197 an h after a consonant at a hyphen that no vowel precedes rejects`() throws
    {
        #expect(Self.error("DUH-NG SH-HOW PEENG") == .unreadableSyllable("HOW"))
        #expect(Self.error("JOO BAHNG TS-HOW") == .unreadableSyllable("HOW"))
        // After a syllable with a vowel, the consonant closes it and h opens the next.
        #expect(try Self.read("HOR-hay") == "ˈhɔɹheɪ")
        #expect(try Self.read("mihk-hah-EEL") == "mɪkhɑˈil")
    }

    @Test
    internal func `D-197 y as a syllable's only vowel is aɪ`() throws {
        #expect(try Self.read("ROOT DRY-foos") == "ˈɹut ˈdɹaɪfus")
        #expect(try Self.read("BIHZ-mahrk MY-rihk") == "ˈbɪzmɑɹk ˈmaɪɹɪk")
        // A syllable that is only y is the consonant j.
        #expect(try Self.read("hahv-Y-AIR") == "hɑvˈjɛɹ")
        // A syllable with another vowel keeps y a consonant.
        #expect(try Self.read("YAH-seer") == "ˈjɑsɪɹ")
    }
}
