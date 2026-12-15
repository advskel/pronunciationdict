import Testing

@testable import PronounceKit

/// Tests of table 2.1's rows beyond their examples (`03` §2, REQ-IPA-7): the row of D-135, and the
/// conditions that R1 found no test for (R1-61).
internal struct CanonicalSequencesTests {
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

    @Test
    internal func `D-135 an r after ɝ or ɚ is not written when no vowel follows it`() throws {
        let rows = [
            IPAPair(input: "sɝɹz", output: "sɝz"),
            IPAPair(input: "ˈstɑɹbɚɹdz", output: "ˈstɑɹbɚdz"),
            IPAPair(input: "oʊˈbɝɹn", output: "oʊˈbɝn"), IPAPair(input: "ˈbɔɚɹ", output: "ˈbɔɚ"),
            IPAPair(input: "ˈtitɝɹ", output: "ˈtitɝ"), IPAPair(input: "tɚɹ", output: "tɚ"),
            // An ɝ or ɚ that another row writes is treated the same way.
            IPAPair(input: "sɜɹɹz", output: "sɝz"), IPAPair(input: "ˈlɛtəɹɹ", output: "ˈlɛtɚ"),
            IPAPair(input: "ˈfaɪɹɹ", output: "ˈfaɪɚ"), IPAPair(input: "tɝɹɹ", output: "tɝ"),
        ]
        for form in [IPAForm.generalAmerican, .keepingVowelsBeforeR] {
            for pair in rows {
                let once = try Self.normalize(pair.input, form: form)
                #expect(once == pair.output, "\(pair.input)")
                #expect(try Self.normalize(once, form: form) == once, "\(pair.input)")
                #expect(!AmericanIPA.isValid(pair.input, form: form), "\(pair.input)")
            }
        }
        // ʌɹ is ɝ in General American only, and then follows the row.
        #expect(try Self.normalize("sʌɹɹz") == "sɝz")
    }

    @Test
    internal func `D-135 before a vowel the r after ɝ or ɚ stays as given`() throws {
        let kept = [
            "ˈbɪtɚˌɹut", "ˌɛləˈmɛntɚɹi", "ˈɛmɚɹəld", "dɪˈtɝɹənt", "ˈkɝɹə", "kɚˈɹɑlədʒɪs",
            "tɝˈɹit",
        ]
        for text in kept {
            #expect(try Self.normalize(text) == text)
            #expect(AmericanIPA.isValid(text))
        }
        // Of two r's, the one before the vowel stays.
        #expect(try Self.normalize("ˈkɝɹɹə") == "ˈkɝɹə")
    }

    @Test
    internal func `REQ-IPA-7 aɪɹ, aʊɹ, and ɔɪɹ stay before an unstressed vowel (R1-61)`() throws {
        // The row applies only when "the ɹ is not followed by a vowel": Irish, dowry, Moira.
        for text in ["ˈaɪɹɪʃ", "ˈfaɪɹi", "ˈdaʊɹi", "ˈmɔɪɹə"] {
            #expect(try Self.normalize(text) == text)
            #expect(try Self.normalize(text, form: .keepingVowelsBeforeR) == text)
        }
        // And əɹ stays before one: memory.
        #expect(try Self.normalize("ˈmɛməɹi") == "ˈmɛməɹi")
    }

    @Test
    internal func `REQ-IPA-7 a row keeps the stress of the vowel it rewrites (R1-61)`() throws {
        let rows = [
            // ɜɹ and ɜ, as Misaki writes person and purpose.
            IPAPair(input: "pˈɜɹsən", output: "ˈpɝsən"),
            IPAPair(input: "pˈɜɹpəs", output: "ˈpɝpəs"),
            IPAPair(input: "dɪtˈɜɹ", output: "dɪˈtɝ"),
            IPAPair(input: "ˌɜɹbənˈaɪt", output: "ˌɝbəˈnaɪt"),
            IPAPair(input: "ˈpɜsən", output: "ˈpɝsən"), IPAPair(input: "ˈhɜɹi", output: "ˈhɝi"),
            // ʌɹ.
            IPAPair(input: "kənˈkʌɹəns", output: "kənˈkɝəns"),
            // əɹ to ɚ, and ɚ to əɹ, under a stress mark.
            IPAPair(input: "kənˈsəɹn", output: "kənˈsɚn"), IPAPair(input: "ˈəɹli", output: "ˈɚli"),
            IPAPair(input: "ˈsɚi", output: "ˈsəɹi"),
            IPAPair(input: "kənˌsɚˈi", output: "kənˌsəˈɹi"),
            // The tense vowels.
            IPAPair(input: "ˌiɹəˈteɪʃən", output: "ˌɪɹəˈteɪʃən"),
            IPAPair(input: "ˈstoʊɹiˌtɛlɚ", output: "ˈstɔɹiˌtɛlɚ"),
        ]
        for pair in rows {
            #expect(try Self.normalize(pair.input) == pair.output, "\(pair.input)")
        }
    }
}
