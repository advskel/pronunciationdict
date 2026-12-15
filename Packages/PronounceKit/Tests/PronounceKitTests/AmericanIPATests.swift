import Testing

@testable import PronounceKit

/// Tests of `normalize` and validity (`03` §2).
internal struct AmericanIPATests {
    /// What M3's readers hand over for the conversion rows of `03` §7, and the stored form.
    private static let conversions: [IPAPair] = [
        IPAPair(input: "bˈʌtən", output: "ˈbʌtən"), IPAPair(input: "pˈibˌɑdi", output: "ˈpiˌbɑdi"),
        IPAPair(input: "ɹˈaɪtəɹ", output: "ˈɹaɪtɚ"), IPAPair(input: "stɹˈɔŋ", output: "stɹɔŋ"),
        IPAPair(input: "ɚˈaɪv", output: "əˈɹaɪv"), IPAPair(input: "kˈæɹi", output: "ˈkɛɹi"),
        IPAPair(input: "fˈaɪɹ", output: "ˈfaɪɚ"), IPAPair(input: "hˈiɹoʊ", output: "ˈhɪɹoʊ"),
        IPAPair(input: "kˈɔtʃ", output: "kɔtʃ"), IPAPair(input: "ˈwʊstəɹ", output: "ˈwʊstɚ"),
        IPAPair(input: "kɑtʃ", output: "kɑtʃ"), IPAPair(input: "dɪˈlulu", output: "dɪˈlulu"),
    ]

    /// Each row of table 2.1, with its example, written and canonical.
    private static let canonicalRows: [IPAPair] = [
        IPAPair(input: "nɜɹs", output: "nɝs"), IPAPair(input: "nɜs", output: "nɝs"),
        IPAPair(input: "ˈhʌɹi", output: "ˈhɝi"), IPAPair(input: "ˈlɛtəɹ", output: "ˈlɛtɚ"),
        IPAPair(input: "ˈmɛmɚi", output: "ˈmɛməɹi"),
        IPAPair(input: "ˈhiɹoʊ", output: "ˈhɪɹoʊ"), IPAPair(input: "ˈkæɹi", output: "ˈkɛɹi"),
        IPAPair(input: "ˈmeɪɹi", output: "ˈmɛɹi"), IPAPair(input: "tuɹ", output: "tʊɹ"),
        IPAPair(input: "ˈstoʊɹi", output: "ˈstɔɹi"),
        IPAPair(input: "faɪɹ ˈwʊd", output: "faɪɚ ˈwʊd"),
        IPAPair(input: "ˈaʊɹ", output: "ˈaʊɚ"), IPAPair(input: "ˈkɔɪɹ", output: "ˈkɔɪɚ"),
    ]

    /// The same rows with a stress mark between the two symbols, which blocks them.
    private static let blockedRows: [IPAPair] = [
        IPAPair(input: "ʌˈɹeɪ", output: "ʌˈɹeɪ"), IPAPair(input: "əˈɹaɪv", output: "əˈɹaɪv"),
        IPAPair(input: "diˈɹeɪl", output: "diˈɹeɪl"), IPAPair(input: "kæˈɹi", output: "kæˈɹi"),
        IPAPair(input: "meɪˈɹi", output: "meɪˈɹi"), IPAPair(input: "tuˈɹeɪ", output: "tuˈɹeɪ"),
        IPAPair(input: "oʊˈɹeɪ", output: "oʊˈɹeɪ"), IPAPair(input: "aɪˈɹi", output: "aɪˈɹi"),
        IPAPair(input: "nɜˈɹi", output: "nɝˈɹi"),
    ]

    /// Normalizes a string.
    ///
    /// - Parameters:
    ///   - text: The string.
    ///   - form: The form.
    /// - Returns: The stored form.
    /// - Throws: `IPAError` when it cannot be normalized.
    private static func normalize(_ text: String, form: IPAForm = .generalAmerican) throws
        -> String
    {
        try AmericanIPA(text, form: form).text
    }

    /// The error that normalizing a string throws.
    ///
    /// - Parameter text: The string.
    /// - Returns: The error, or nil when it normalizes.
    private static func error(_ text: String) -> IPAError? {
        do {
            _ = try AmericanIPA(text)
            return nil
        } catch {
            return error
        }
    }

    @Test(arguments: conversions)
    internal func `REQ-IPA-8 the conversion rows of 03 section 7 normalize`(_ pair: IPAPair) throws
    {
        #expect(try Self.normalize(pair.input) == pair.output)
        #expect(AmericanIPA.isValid(pair.output))
    }

    @Test
    internal func `REQ-IPA-1 every symbol of the set is read`() throws {
        for vowel in IPASymbols.vowels {
            #expect(try Self.normalize("ˈ\(vowel)tə") == "ˈ\(vowel)tə", "\(vowel)")
        }
        for consonant in IPASymbols.consonants {
            #expect(try Self.normalize("ˈæ\(consonant)ə").contains(consonant), "\(consonant)")
        }
    }

    @Test
    internal func `REQ-IPA-2 a symbol outside the set is rejected and named`() {
        #expect(Self.error("/ˈpibədi/") == .unknownSymbol("/"))
        #expect(Self.error("ɡo") == .unknownSymbol("o"))
        #expect(Self.error("gʊd") == .unknownSymbol("g"))
        #expect(Self.error("ˈpiː") == .unknownSymbol("ː"))
        #expect(Self.error("ˈɹeɪd") == nil)
        #expect(Self.error("ˈreɪd") == .unknownSymbol("r"))
        #expect(Self.error("ˈpi\tbədi") == .unknownSymbol("\t"))
        #expect(throws: IPAError.unknownSymbol("x")) {
            try AmericanIPA(tokens: [[.phoneme("x"), .phoneme("ɪ")]])
        }
    }

    @Test
    internal func `REQ-IPA-3 two-letter phonemes are read greedily`() throws {
        #expect(try Self.normalize("ˈtʃɪp") == "tʃɪp")
        #expect(try Self.normalize("ˈtʃɪp") != "t.ʃɪp")
        let ipa = try AmericanIPA("ˈbɔɪ")
        #expect(ipa.words[0][0].nucleus == ["ɔɪ"])
    }

    @Test
    internal func `REQ-IPA-4 a dot keeps t and sh, d and zh, and aw and ih apart`() throws {
        #expect(try Self.normalize("ˈkɔɹt.ʃɪp") == "ˈkɔɹt.ʃɪp")
        #expect(try Self.normalize("ˈdɹɔ.ɪŋ") == "ˈdɹɔ.ɪŋ")
        #expect(try Self.normalize("ˈɡʊd.ʒɑb") == "ˈɡʊd.ʒɑb")
        // Separate phonemes from a reader get their dot.
        let tokens: [[IPAToken]] = [
            [
                .stress(.primary), .phoneme("d"), .phoneme("ɹ"), .phoneme("ɔ"), .phoneme("ɪ"),
                .phoneme("ŋ"),
            ]
        ]
        #expect(try AmericanIPA(tokens: tokens).text == "ˈdɹɔ.ɪŋ")
        // A stress mark between them is enough.
        #expect(try Self.normalize("ˌaʊtˈʃaɪn") == "ˌaʊtˈʃaɪn")
        #expect(try Self.normalize("ˌaʊt.ˈʃaɪn") == "ˌaʊtˈʃaɪn")
    }

    @Test
    internal func `D-79 a dot rule 4 does not call for is dropped`() throws {
        #expect(try Self.normalize("ˈpi.bə.di") == "ˈpibədi")
        #expect(try Self.normalize(".ˈpi.") == "pi")
    }

    @Test
    internal func `REQ-IPA-5 a one-word, one-syllable pronunciation has no stress mark`() throws {
        #expect(try Self.normalize("ˈkɑtʃ") == "kɑtʃ")
        #expect(try Self.normalize("ˌkɑtʃ") == "kɑtʃ")
        #expect(try Self.normalize("dɪ ˈmɔɪn") == "dɪ ˈmɔɪn")
        #expect(try Self.normalize("ˌseɪnt ˈpɔl") == "ˌseɪnt ˈpɔl")
    }

    @Test
    internal func `REQ-IPA-6 a word with no vowel is rejected`() {
        #expect(Self.error("ʃ") == .wordWithoutVowel)
        #expect(Self.error("ˈpibədi st") == .wordWithoutVowel)
    }

    @Test
    internal func `D-152 an unmarked diphthong before r-colored schwa takes the primary stress`()
        throws
    {
        // Made so by table 2.1.
        #expect(try Self.normalize("faɪɹ") == "ˈfaɪɚ")
        #expect(try Self.normalize("skaʊɹ") == "ˈskaʊɚ")
        #expect(try Self.normalize("waɪɹd") == "ˈwaɪɚd")
        #expect(try Self.normalize("kɔɪɹ") == "ˈkɔɪɚ")
        #expect(try Self.normalize("faɪəɹ") == "ˈfaɪɚ")
        // Written so.
        #expect(try Self.normalize("aʊɚ") == "ˈaʊɚ")
        #expect(try Self.normalize("faɪɚ", form: .keepingVowelsBeforeR) == "ˈfaɪɚ")
        // A mark anywhere, another vowel, or another word leaves the rule out.
        #expect(Self.error("ˌfaɪɚ") == .noPrimaryStress)
        #expect(try Self.normalize("faɪˈɚ") == "faɪˈɚ")
        #expect(Self.error("feɪɚ") == .noPrimaryStress)
        #expect(Self.error("faɪɚɪŋ") == .noPrimaryStress)
        #expect(Self.error("faɪɹ aʊɚ") == .noPrimaryStress)
        #expect(Self.error("ɚaɪ") == .noPrimaryStress)
        let tokens: [[IPAToken]] = [[.phoneme("aʊ"), .phoneme("ɹ")]]
        #expect(try AmericanIPA(tokens: tokens).text == "ˈaʊɚ")
    }

    @Test
    internal func `D-78 two or more syllables need a primary stress`() {
        #expect(Self.error("ˌpibədi") == .noPrimaryStress)
        #expect(Self.error("faɪɹ ˈwʊd") == nil)
        #expect(Self.error("aɪɚ ɚ") == .noPrimaryStress)
        #expect(Self.error("dɪ mɔɪn") == .noPrimaryStress)
        #expect(Self.error("kɑtʃ") == nil)
    }

    @Test
    internal func `D-79 broken stress marks and empty strings are rejected`() {
        #expect(Self.error("pibədiˈ") == .markWithoutVowel)
        #expect(Self.error("ˈ dɪ") == .markWithoutVowel)
        #expect(Self.error("ˈˌpi") == .twoMarksBeforeOneVowel)
        #expect(Self.error("ˈpˈi") == .twoMarksBeforeOneVowel)
        #expect(Self.error("") == .empty)
        #expect(Self.error("   ") == .empty)
        #expect(throws: IPAError.empty) { try AmericanIPA(tokens: []) }
    }

    @Test
    internal func `D-79 extra spaces are trimmed and collapsed`() throws {
        #expect(try Self.normalize("  dɪ   ˈmɔɪn ") == "dɪ ˈmɔɪn")
    }

    @Test
    internal func `REQ-IPA-7 each row of table 2.1 is written canonically`() throws {
        for pair in Self.canonicalRows {
            #expect(try Self.normalize(pair.input) == pair.output, "\(pair.input)")
        }
    }

    @Test
    internal func `REQ-IPA-7 a stress mark between the two symbols blocks a row`() throws {
        for pair in Self.blockedRows {
            #expect(try Self.normalize(pair.input) == pair.output, "\(pair.input)")
        }
    }

    @Test
    internal func `D-76 a row is blocked where the mark ends up, not where the source put it`()
        throws
    {
        #expect(try Self.normalize("diɹˈeɪl") == "diˈɹeɪl")
        #expect(try Self.normalize("juɹˈoʊpə") == "juˈɹoʊpə")
        // A mark before ɹ that moves past it does not block the row.
        #expect(try Self.normalize("ˈhʌɹtæ") == "ˈhɝtæ")
        #expect(try Self.normalize("əˈɹtæ") == "ɚˈtæ")
    }

    @Test
    internal func `REQ-IPA-10 a kept form leaves each merging row alone`() throws {
        let form = IPAForm.keepingVowelsBeforeR
        for kept in ["ˈmæɹi", "ˈhʌɹi", "ˈmeɪɹi", "niɹ", "tuɹ", "foʊɹ", "ˈhiɹoʊ"] {
            #expect(try Self.normalize(kept, form: form) == kept)
            #expect(AmericanIPA.isValid(kept, form: form))
            #expect(!AmericanIPA.isValid(kept))
        }
        // The rows that only change notation still apply.
        #expect(try Self.normalize("nɜɹs", form: form) == "nɝs")
        #expect(try Self.normalize("ˈlɛtəɹ", form: form) == "ˈlɛtɚ")
        #expect(try Self.normalize("ˈmɛmɚi", form: form) == "ˈmɛməɹi")
        #expect(try Self.normalize("ˈfaɪɹ", form: form) == "ˈfaɪɚ")
    }

    @Test
    internal func `D-75 every General American string is valid in the kept form`() {
        for pair in Self.conversions {
            #expect(AmericanIPA.isValid(pair.output, form: .keepingVowelsBeforeR))
        }
    }

    @Test
    internal func `REQ-IPA-8 stress marks move to syllable starts`() throws {
        #expect(try Self.normalize("pˈibədi") == "ˈpibədi")
        #expect(try Self.normalize("bɪˈlɹɪkə") == "bɪlˈɹɪkə")
        #expect(try Self.normalize("bɪlɹˈɪkə") == "bɪlˈɹɪkə")
        #expect(try Self.normalize("ɪlˈɛktɹɪk") == "ɪˈlɛktɹɪk")
    }

    @Test
    internal func `REQ-IPA-8 normalizing twice changes nothing`() throws {
        let inputs =
            Self.conversions.map(\.input) + Self.canonicalRows.map(\.input)
            + Self.blockedRows.map(\.input) + ["diɹˈeɪl", "ˈhʌɹtæ", "əˈɹtæ", "ˌaʊt.ˈʃaɪn"]
        for form in [IPAForm.generalAmerican, .keepingVowelsBeforeR] {
            for input in inputs {
                let once = try Self.normalize(input, form: form)
                #expect(try Self.normalize(once, form: form) == once, "\(input)")
                #expect(AmericanIPA.isValid(once, form: form))
            }
        }
    }

    @Test
    internal func `REQ-IPA-8 a string is valid exactly when normalizing changes nothing`() {
        #expect(AmericanIPA.isValid("ˈpibədi"))
        #expect(!AmericanIPA.isValid("pˈibədi"))
        #expect(!AmericanIPA.isValid("ˈkɑtʃ"))
        #expect(!AmericanIPA.isValid("ˈpi.bədi"))
        #expect(!AmericanIPA.isValid("x"))
    }

    @Test
    internal func `REQ-IPA-8 the text is the description`() throws {
        let ipa = try AmericanIPA("ˈpibədi")
        #expect(ipa.description == "ˈpibədi")
        #expect(ipa == (try AmericanIPA("pˈibədi")))
    }

    @Test
    internal func `REQ-IPA-5 a one-syllable word is one value with or without its mark (R1-58)`()
        throws
    {
        let plain = try AmericanIPA("kɑtʃ")
        let primary = try AmericanIPA("ˈkɑtʃ")
        let secondary = try AmericanIPA("ˌkɑtʃ")
        let fromTokens = try AmericanIPA(tokens: [
            [.stress(.primary), .phoneme("k"), .phoneme("ɑ"), .phoneme("tʃ")]
        ])
        #expect(primary.text == "kɑtʃ")
        #expect(plain == primary)
        #expect(plain == secondary)
        #expect(plain == fromTokens)
        #expect(plain.hashValue == primary.hashValue)
        #expect(Set([plain, primary, secondary, fromTokens]).count == 1)
        // The mark its source gave is nowhere kept.
        #expect(primary.words[0][0].stress == .unstressed)
        #expect(primary.isOneSyllable)
        #expect(try !AmericanIPA("ðə ˈkɑtʃ").isOneSyllable)
        #expect(try !AmericanIPA("ˈpibədi").isOneSyllable)
    }

    @Test
    internal func `REQ-IPA-8 values are equal exactly when their texts are (R1-58)`() throws {
        #expect(try AmericanIPA("ˈpibədi") == AmericanIPA("pˈibədi"))
        #expect(try AmericanIPA("ˈpibədi") != AmericanIPA("ˈpiˌbɑdi"))
        #expect(try AmericanIPA("ˈmɛɹi") == AmericanIPA("ˈmɛɹi", form: .keepingVowelsBeforeR))
        #expect(try AmericanIPA("ˈmɛɹi") != AmericanIPA("ˈmæɹi", form: .keepingVowelsBeforeR))
    }
}
