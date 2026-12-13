import Testing

@testable import PronounceKit

/// Tests of the respelling (`03` §5), including the respelling table of `03` §7.
internal struct RespellingConverterTests {
    /// The respelling table of `03` §7.
    ///
    /// Each row checks normalizing, syllables, and respelling.
    private static let table: [RespellingVector] = [
        RespellingVector(word: "Peabody", ipa: "ˈpibədi", respelling: "PEE-buh-dee"),
        RespellingVector(word: "epitome", ipa: "ɪˈpɪtəmi", respelling: "ih-PIT-uh-mee"),
        RespellingVector(word: "Leominster", ipa: "ˈlɛmɪnstɚ", respelling: "LEM-in-ster"),
        RespellingVector(word: "Worcester", ipa: "ˈwʊstɚ", respelling: "WUUSS-ter"),
        RespellingVector(
            word: "Massachusetts", ipa: "ˌmæsəˈtʃusɪts", respelling: "mass-uh-CHOO-sits"),
        RespellingVector(
            word: "pronunciation", ipa: "pɹəˌnʌnsiˈeɪʃən", respelling: "pruh-nun-see-AY-shuhn"),
        RespellingVector(
            word: "situationship", ipa: "ˌsɪtʃuˈeɪʃənʃɪp", respelling: "sich-oo-AY-shuhn-ship"),
        RespellingVector(word: "electric", ipa: "ɪˈlɛktɹɪk", respelling: "ih-LEK-trik"),
        RespellingVector(word: "Billerica", ipa: "bɪlˈɹɪkə", respelling: "bil-RIK-uh"),
        RespellingVector(word: "Koch", ipa: "kɑtʃ", respelling: "KAHCH"),
        RespellingVector(word: "price", ipa: "pɹaɪs", respelling: "PRYSS"),
        RespellingVector(word: "ice", ipa: "aɪs", respelling: "EYESS"),
        RespellingVector(word: "tiny", ipa: "ˈtaɪni", respelling: "TY-nee"),
        RespellingVector(word: "idea", ipa: "aɪˈdiə", respelling: "eye-DEE-uh"),
        RespellingVector(word: "Paris", ipa: "ˈpɛɹɪs", respelling: "PAIR-iss"),
        RespellingVector(word: "story", ipa: "ˈstɔɹi", respelling: "STOR-ee"),
        RespellingVector(word: "arrive", ipa: "əˈɹaɪv", respelling: "uh-RYV"),
        RespellingVector(word: "hurry", ipa: "ˈhɝi", respelling: "HUR-ee"),
        RespellingVector(word: "fire", ipa: "ˈfaɪɚ", respelling: "FY-er"),
        RespellingVector(word: "button", ipa: "ˈbʌtən", respelling: "BUT-uhn"),
        RespellingVector(word: "think", ipa: "θɪŋk", respelling: "THINK"),
        RespellingVector(word: "finger", ipa: "ˈfɪŋɡɚ", respelling: "FING-ger"),
        RespellingVector(word: "music", ipa: "ˈmjuzɪk", respelling: "MYOO-zik"),
        RespellingVector(word: "drawing", ipa: "ˈdɹɔ.ɪŋ", respelling: "DRAW-ing"),
        RespellingVector(word: "courtship", ipa: "ˈkɔɹt.ʃɪp", respelling: "KORT-ship"),
        RespellingVector(word: "Des Moines", ipa: "dɪ ˈmɔɪn", respelling: "dih MOYN"),
    ]

    /// Respells a pronunciation that must already be valid.
    ///
    /// - Parameters:
    ///   - text: The pronunciation.
    ///   - form: The form it is valid in.
    /// - Returns: Its respelling.
    /// - Throws: `IPAError` when it is not valid.
    private static func respell(_ text: String, form: IPAForm = .generalAmerican) throws
        -> String
    {
        RespellingConverter.respell(try AmericanIPA(text, form: form))
    }

    @Test(arguments: table)
    internal func `REQ-RSP-1 the respelling table of 03 section 7`(_ row: RespellingVector) throws {
        let ipa = try AmericanIPA(row.ipa)
        #expect(ipa.text == row.ipa)
        #expect(RespellingConverter.respell(ipa) == row.respelling)
    }

    @Test
    internal func `REQ-RSP-2 only primary stress is in capitals`() throws {
        // Secondary stress looks unstressed (D-17).
        #expect(try Self.respell("ˈpiˌbɑdi") == "PEE-bah-dee")
        // Every primary stress the source gave is in capitals.
        #expect(try Self.respell("ˈɡʊdˈbaɪ") == "GUUD-BY")
        // The only syllable of a one-word pronunciation is in capitals (D-18).
        #expect(try Self.respell("ˈkɑtʃ") == "KAHCH")
        // An unstressed one-syllable word of several words is not.
        #expect(try Self.respell("ðə ˈkɑtʃ") == "dhuh KAHCH")
    }

    @Test
    internal func `REQ-RSP-3 each vowel open and closed`() throws {
        let rows = [
            ("ˈbɪ.oʊ", "BIH-oh"), ("ˈbɪt", "BIT"), ("ˈbɛ.oʊ", "BEH-oh"), ("ˈbɛt", "BET"),
            ("ˈbʌ.oʊ", "BUH-oh"), ("ˈbʌt", "BUT"), ("ˈbæ.oʊ", "BA-oh"), ("ˈbæt", "BAT"),
            ("ˈbʊ.oʊ", "BUU-oh"), ("ˈbʊk", "BUUK"), ("ˈbi.ə", "BEE-uh"), ("bət ˈbi", "buht BEE"),
            ("ˈbeɪ", "BAY"), ("ˈbɑ", "BAH"), ("ˈbɔ", "BAW"), ("ˈboʊ", "BOH"), ("ˈbu", "BOO"),
            ("ˈbaʊ", "BOW"), ("ˈbɔɪ", "BOY"), ("ˈbɝd", "BURD"), ("ˈbɛtɚ", "BET-er"),
            ("ˈkɑɹ", "KAR"), ("ˈkɑɹt", "KART"), ("ˈfɔɹ", "FOR"), ("ˈhɛɹ", "HAIR"),
            ("ˈhɪɹ", "HEER"), ("ˈtʊɹ", "TOOR"),
        ]
        for (ipa, respelling) in rows {
            #expect(try Self.respell(ipa) == respelling, "\(ipa)")
        }
    }

    @Test
    internal func `REQ-RSP-4 eye alone or after j, y after a consonant`() throws {
        #expect(try Self.respell("aɪ") == "EYE")
        #expect(try Self.respell("ˈjaɪks") == "YEYEKS")
        #expect(try Self.respell("ˈbaɪ") == "BY")
        #expect(try Self.respell("ˈspaɪ") == "SPY")
    }

    @Test
    internal func `REQ-RSP-5 the consonants of table 5.2`() throws {
        #expect(try Self.respell("ɡɪθ") == "GITH")
        #expect(try Self.respell("ˈðɛʃ") == "DHESH")
        #expect(try Self.respell("ˈʒɪtʃ") == "ZHICH")
        #expect(try Self.respell("ˈdʒɪŋ") == "JING")
        #expect(try Self.respell("ˈjɛɹ") == "YAIR")
        let letters = [
            "p": "P", "b": "B", "t": "T", "d": "D", "k": "K", "ɡ": "G", "f": "F", "v": "V",
            "θ": "TH", "ð": "DH", "s": "S", "z": "Z", "ʃ": "SH", "ʒ": "ZH", "h": "H", "tʃ": "CH",
            "dʒ": "J", "m": "M", "n": "N", "ŋ": "NG", "l": "L", "ɹ": "R", "j": "Y", "w": "W",
        ]
        #expect(letters.count == IPASymbols.consonants.count)
        for (consonant, written) in letters {
            #expect(try Self.respell("\(consonant)ʌt") == written + "UT")
        }
    }

    @Test
    internal func `REQ-RSP-5 s alone after the nucleus is ss`() throws {
        #expect(try Self.respell("ˈʌs") == "USS")
        #expect(try Self.respell("ˈmɑɹs") == "MARSS")
        #expect(try Self.respell("ˈæsk") == "ASK")
        #expect(try Self.respell("ˈsɪt") == "SIT")
        #expect(try Self.respell("ˈbeɪsɪk") == "BAY-sik")
    }

    @Test
    internal func `REQ-RSP-5 ng is n before k or g in its own syllable`() throws {
        #expect(try Self.respell("ˈθɪŋk") == "THINK")
        #expect(try Self.respell("ˈsɪŋ") == "SING")
        #expect(try Self.respell("ˈɪŋkɚ") == "ING-ker")
        #expect(try Self.respell("ˈsɪŋɚ") == "SING-er")
    }

    @Test
    internal func `REQ-SYL-4 a stressed short vowel takes the next consonant`() throws {
        #expect(try Self.respell("ˈsɪstɚ") == "SISS-ter")
        // Secondary stress counts, as in Massachusetts.
        #expect(try Self.respell("ˌtɛnəˈsi") == "ten-uh-SEE")
        // An unstressed or long vowel takes nothing.
        #expect(try Self.respell("bəˈnænə") == "buh-NAN-uh")
        #expect(try Self.respell("ˈtaɪni") == "TY-nee")
    }

    @Test
    internal func `REQ-SYL-4 never before h, j, or w`() throws {
        #expect(try Self.respell("ˈæhɑ") == "A-hah")
        #expect(try Self.respell("ˈmɛju") == "MEH-yoo")
        #expect(try Self.respell("ˈʌwɑ") == "UH-wah")
    }

    @Test
    internal func `D-80 rule 4 never takes r`() throws {
        #expect(try Self.respell("ˌhɪˈɹoʊ") == "hih-ROH")
        #expect(try Self.respell("ˌæˈɹoʊ") == "a-ROH")
    }

    @Test
    internal func `D-77 rule 4 moves no stress mark`() throws {
        let metro = try AmericanIPA("ˈmɛˌtɹoʊ")
        #expect(metro.text == "ˈmɛˌtɹoʊ")
        #expect(RespellingConverter.respell(metro) == "MET-roh")
    }

    @Test
    internal func `D-81 a kept short vowel before r is respelled with rr`() throws {
        let form = IPAForm.keepingVowelsBeforeR
        #expect(try Self.respell("ˈmæɹi", form: form) == "MARR-ee")
        #expect(try Self.respell("ˈhʌɹi", form: form) == "HURR-ee")
        #expect(try Self.respell("ˈkæɹət", form: form) == "KARR-uht")
        // Before a stressed syllable, D-80 holds.
        #expect(try Self.respell("ˌkæˈɹi", form: form) == "ka-REE")
        // The other kept forms read as they are.
        #expect(try Self.respell("ˈmeɪɹi", form: form) == "MAY-ree")
        #expect(try Self.respell("foʊɹ", form: form) == "FOHR")
        #expect(try Self.respell("tuɹ", form: form) == "TOOR")
        #expect(try Self.respell("niɹ", form: form) == "NEER")
        #expect(try Self.respell("ˈmɛɹi", form: form) == "MAIR-ee")
    }
}
