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
        RespellingVector(word: "price", ipa: "pɹaɪs", respelling: "PRĪSS"),
        RespellingVector(word: "ice", ipa: "aɪs", respelling: "ĪSS"),
        RespellingVector(word: "tiny", ipa: "ˈtaɪni", respelling: "TĪ-nee"),
        RespellingVector(word: "idea", ipa: "aɪˈdiə", respelling: "ī-DEE-uh"),
        RespellingVector(word: "Paris", ipa: "ˈpɛɹɪs", respelling: "PAIR-iss"),
        RespellingVector(word: "story", ipa: "ˈstɔɹi", respelling: "STOR-ee"),
        RespellingVector(word: "arrive", ipa: "əˈɹaɪv", respelling: "uh-RĪV"),
        RespellingVector(word: "hurry", ipa: "ˈhɝi", respelling: "HUR-ee"),
        RespellingVector(word: "fire", ipa: "ˈfaɪɚ", respelling: "FĪ-er"),
        RespellingVector(word: "button", ipa: "ˈbʌtən", respelling: "BUT-uhn"),
        RespellingVector(word: "think", ipa: "θɪŋk", respelling: "THINK"),
        RespellingVector(word: "finger", ipa: "ˈfɪŋɡɚ", respelling: "FING-ger"),
        RespellingVector(word: "music", ipa: "ˈmjuzɪk", respelling: "MYOO-zik"),
        RespellingVector(word: "drawing", ipa: "ˈdɹɔ.ɪŋ", respelling: "DRAW-ing"),
        RespellingVector(word: "courtship", ipa: "ˈkɔɹt.ʃɪp", respelling: "KORT-ship"),
        RespellingVector(word: "Des Moines", ipa: "dɪ ˈmɔɪn", respelling: "dih MOYN"),
        RespellingVector(word: "Brevoort", ipa: "ˌbɹɛˈvɔɹt", respelling: "breh-VORT"),
    ]

    /// Respells a pronunciation that must already be valid.
    ///
    /// - Parameters:
    ///   - text: The pronunciation.
    ///   - form: The form it is valid in.
    /// - Returns: Its respelling's letters.
    /// - Throws: `IPAError` when it is not valid.
    private static func respell(_ text: String, form: IPAForm = .generalAmerican) throws
        -> String
    {
        RespellingConverter.respell(try AmericanIPA(text, form: form)).text
    }

    @Test(arguments: table)
    internal func `REQ-RSP-1 the respelling table of 03 section 7`(_ row: RespellingVector) throws {
        let ipa = try AmericanIPA(row.ipa)
        #expect(ipa.text == row.ipa)
        #expect(RespellingConverter.respell(ipa).text == row.respelling)
    }

    @Test
    internal func `REQ-RSP-2 only primary stress is in capitals`() throws {
        // Secondary stress looks unstressed (D-17).
        #expect(try Self.respell("ˈpiˌbɑdi") == "PEE-bah-dee")
        // Every primary stress the source gave is in capitals.
        #expect(try Self.respell("ˈɡʊdˈbaɪ") == "GUUD-BĪ")
        // The only syllable of a one-word pronunciation is in capitals (D-18).
        #expect(try Self.respell("ˈkɑtʃ") == "KAHCH")
        // An unstressed one-syllable word of several words is not.
        #expect(try Self.respell("ðə ˈkɑtʃ") == "thuh KAHCH")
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
    internal func `REQ-RSP-4 the vowel of my is the long i of printed dictionaries`() throws {
        // D-451: WĪND, to turn, is not WIND, the moving air.
        #expect(try Self.respell("waɪnd") == "WĪND")
        #expect(try Self.respell("wɪnd") == "WIND")
        #expect(try Self.respell("aɪ") == "Ī")
        #expect(try Self.respell("ˈaɪtəm") == "Ī-tuhm")
        #expect(try Self.respell("ˈliˌvaɪ") == "LEE-vī")
        #expect(try Self.respell("ˈjaɪks") == "YĪKS")
        #expect(try Self.respell("ˈspaɪ") == "SPĪ")
        // One character, so that copied text has one letter for the sound.
        #expect(try Self.respell("maɪ").unicodeScalars.map(\.value) == [0x4D, 0x12A])
    }

    @Test
    internal func `REQ-RSP-5 the consonants of table 5.2`() throws {
        #expect(try Self.respell("ɡɪθ") == "GITH")
        #expect(try Self.respell("ˈðɛʃ") == "THESH")
        #expect(try Self.respell("ˈʒɪtʃ") == "ZHICH")
        #expect(try Self.respell("ˈdʒɪŋ") == "JING")
        #expect(try Self.respell("ˈjɛɹ") == "YAIR")
        let letters = [
            "p": "P", "b": "B", "t": "T", "d": "D", "k": "K", "ɡ": "G", "f": "F", "v": "V",
            "θ": "TH", "ð": "TH", "s": "S", "z": "Z", "ʃ": "SH", "ʒ": "ZH", "h": "H", "tʃ": "CH",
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
        #expect(try Self.respell("ˈtaɪni") == "TĪ-nee")
    }

    @Test
    internal func `D-214 rule 4 leaves the lone consonant before a primary stress`() throws {
        #expect(try Self.respell("ˌdɛˈmɔɪn") == "deh-MOYN")
        #expect(try Self.respell("ˌbɹɛˈvɔɹt") == "breh-VORT")
        // Before a secondary stress, or from two consonants, it still takes one.
        #expect(try Self.respell("ˈmɛˌtɹoʊ") == "MET-roh")
        #expect(try Self.respell("ˌpɛˈtɹoʊl") == "pet-ROHL")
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
        #expect(RespellingConverter.respell(metro).text == "MET-roh")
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

    @Test
    internal func `D-134 only a primary stress keeps an r out of the nucleus before it`() throws {
        // The same respelling whether or not the source marks the secondary stress.
        let rows = [
            ("ˈklɔˌɹin", "ˈklɔɹin", "KLOR-een"), ("ˈɛˌɹeɪt", "ˈɛɹeɪt", "AIR-ayt"),
            ("ˈɪˌɹeɪk", "ˈɪɹeɪk", "EER-ayk"), ("ˈnʊˌɹɑn", "ˈnʊɹɑn", "NOOR-ahn"),
            ("ˈbɔˌɹæks", "ˈbɔɹæks", "BOR-aks"), ("ˈzɑˌɹizəm", "ˈzɑɹizəm", "ZAR-ee-zuhm"),
            ("ˈfɔˌɹeɪ", "ˈfɔɹeɪ", "FOR-ay"), ("ˈklɔˌɹaɪd", "ˈklɔɹaɪd", "KLOR-īd"),
        ]
        for (marked, unmarked, respelling) in rows {
            #expect(try Self.respell(marked) == respelling, "\(marked)")
            #expect(try Self.respell(unmarked) == respelling, "\(unmarked)")
            // The IPA keeps its mark before the ɹ.
            #expect(try AmericanIPA(marked).text == marked)
        }
        // A secondary stress on the vowel before the ɹ counts as a primary one does.
        #expect(try Self.respell("ˈwɛlˌfɛˌɹizəm") == "WEL-fair-ee-zuhm")
        #expect(try Self.respell("ˈɛpəˌkjʊˌɹin") == "EP-uh-kyoor-een")
        // A primary stress still stops it (D-80), on each of the five vowels.
        #expect(try Self.respell("ˌhɪˈɹoʊ") == "hih-ROH")
        #expect(try Self.respell("ˌfɔˈɹɛnsɪk") == "faw-REN-sik")
        #expect(try Self.respell("ˌmɑˈɹɑkə") == "mah-RAH-kuh")
        #expect(try Self.respell("ˌflʊˈɹɛsənt") == "fluu-RESS-uhnt")
        #expect(try Self.respell("ˌdɛˈɹeɪl") == "deh-RAYL")
        // Other vowels never took the ɹ, and do not now.
        #expect(try Self.respell("ˈaɪˌɹeɪt") == "Ī-rayt")
        #expect(try Self.respell("ˈmæˌɹi", form: .keepingVowelsBeforeR) == "MA-ree")
    }

    @Test
    internal func `D-137 an unstressed vowel before the r leaves it where the IPA has it`() throws {
        // D-134 applies only after a stressed vowel: these keep the respelling they had.
        #expect(try Self.respell("ˌæntɪˌɹɛvəˈluʃən") == "an-tih-rev-uh-LOO-shuhn")
        #expect(try Self.respell("ˈkoʊdɪˌɹɛktɪŋ") == "KOH-dih-rek-ting")
        #expect(try Self.respell("fəˈmɪlɪˌɹaɪzɪŋ") == "fuh-MIL-ih-rī-zing")
        #expect(try Self.respell("ˈænjʊˌɹɪzəm") == "AN-yuu-riz-uhm")
        #expect(try Self.respell("ˈfɹifɔˌɹɔl") == "FREE-faw-rawl")
        #expect(try Self.respell("ˈæʃɑˌɹɑ") == "ASH-ah-rah")
        // Tourism, whose ʊ is stressed, starts TOOR either way. With the secondary stress marked,
        // REQ-SYL-4 closes that syllable; without it, nothing does.
        #expect(try Self.respell("ˈtʊˌɹɪzəm") == "TOOR-iz-uhm")
        #expect(try Self.respell("ˈtʊɹɪzəm") == "TOOR-ih-zuhm")
        // The stress that counts is the one on the vowel before the ɹ, primary or secondary.
        #expect(try Self.respell("ˈtɪˌɹeɪd") == "TEER-ayd")
        #expect(try Self.respell("ˌtɪˌɹeɪˈdi") == "teer-ay-DEE")
        #expect(try Self.respell("tɪˌɹeɪˈdi") == "tih-ray-DEE")
    }

    @Test
    internal func `REQ-SYL-4 a nucleus that holds r takes no consonant (R1-61)`() throws {
        // "(with no ɹ)": PEER-sing, not PEERSS-ing.
        #expect(try Self.respell("ˈpɪɹsɪŋ") == "PEER-sing")
        #expect(try Self.respell("ˈhɛɹdu") == "HAIR-doo")
        #expect(try Self.respell("ˈtʊɹnəmənt") == "TOOR-nuh-muhnt")
        // Nor does one that D-134 gave its ɹ.
        #expect(try Self.respell("ˈpɪˌɹeɪt") == "PEER-ayt")
    }

    @Test
    internal func `REQ-RSP-4 the long i is the same after every opening (R1-61)`() throws {
        #expect(try Self.respell("kjaɪ") == "KYĪ")
        #expect(try Self.respell("ˈfjaɪɚ") == "FYĪ-er")
        #expect(try Self.respell("skaɪ") == "SKĪ")
        #expect(try Self.respell("ˈæˌlaɪ") == "AL-ī")
    }

    @Test
    internal func `REQ-RSP-5 ng is n before k or g wherever they share a syllable (R1-62)`() throws
    {
        // Before ɡ as before k, among closing consonants (R1-61).
        #expect(try Self.respell("lɪŋɡz") == "LINGZ")
        #expect(try Self.respell("lɪŋks") == "LINKS")
        // And among opening consonants, where only a word's first syllable can have them.
        #expect(try Self.respell("ŋkɑ") == "NKAH")
        #expect(try Self.respell("ŋɡɑ") == "NGAH")
        #expect(try Self.respell("ŋɑ") == "NGAH")
        // Not across a syllable boundary.
        #expect(try Self.respell("ˈfɪŋɡɚ") == "FING-ger")
        #expect(try Self.respell("ˈæŋkɚ") == "ANG-ker")
    }

    @Test
    internal func `D-81 rr after a secondary stress too, never before a stressed vowel (R1-61)`()
        throws
    {
        let form = IPAForm.keepingVowelsBeforeR
        #expect(try Self.respell("ˌmæɹiˈɛtə", form: form) == "marr-ee-ET-uh")
        #expect(try Self.respell("ˌhʌɹiˈkeɪn", form: form) == "hurr-ee-KAYN")
        #expect(try Self.respell("ˈmæˌɹi", form: form) == "MA-ree")
        // An unstressed æ or ʌ takes nothing.
        #expect(try Self.respell("mæɹiˈɛtə", form: form) == "ma-ree-ET-uh")
    }

    @Test
    internal func `REQ-RSP-6 a respelling is letters, from a valid pronunciation (R1-61)`()
        throws
    {
        // Only a valid American pronunciation exists as a value to respell.
        #expect(throws: IPAError.self) { try AmericanIPA("ˈʃpɛːtsl̩") }
        #expect(throws: IPAError.self) { try AmericanIPA("PEE-buh-dee") }
        // And what comes out holds plain letters and ī, hyphens, and spaces only (D-6, D-451), in
        // either form.
        let plain = Set("ABCDEFGHIJKLMNOPQRSTUVWXYZĪabcdefghijklmnopqrstuvwxyzī- ")
        for row in Self.table {
            #expect(try Self.respell(row.ipa).allSatisfy(plain.contains), "\(row.word)")
        }
        for text in ["ˈmæɹi", "ˈhʌɹi", "foʊɹ", "ˈdɹɔ.ɪŋ ˈkɔɹt.ʃɪp"] {
            let respelling = try Self.respell(text, form: .keepingVowelsBeforeR)
            #expect(respelling.allSatisfy(plain.contains), "\(text)")
        }
    }
}
