import Testing

@testable import PronounceKit

/// Tests of the reader of Wikipedia's accent-neutral code (`03` §3.4, REQ-CONV-4).
internal struct WikipediaReaderTests {
    /// Reads one variant written as space-separated parameters.
    ///
    /// - Parameters:
    ///   - text: The parameters, separated by spaces.
    ///   - form: The form to read in.
    ///   - spelling: The spelling pronounced.
    /// - Returns: The readings' texts.
    /// - Throws: `NotationError` when the reader refuses the variant.
    private static func read(
        _ text: String, form: IPAForm = .generalAmerican, spelling: String = ""
    ) throws -> [String] {
        let parameters = text.split(separator: " ").map(String.init)
        return try WikipediaReader.readings(of: parameters, form: form, spelling: spelling)
            .map(\.text)
    }

    /// The error a variant gives.
    ///
    /// - Parameter text: The parameters, separated by spaces.
    /// - Returns: The reader's error, or nil when it reads.
    private static func error(_ text: String) -> NotationError? {
        do {
            _ = try read(text)
            return nil
        } catch let error as NotationError {
            return error
        } catch {
            return nil
        }
    }

    @Test
    internal func `REQ-CONV-4 the Wikipedia rows of the conversion vectors`() throws {
        #expect(try Self.read("ˈ w ʊ s t ər") == ["ˈwʊstɚ"])
        #expect(try Self.read("k ɒ tʃ") == ["kɑtʃ"])
    }

    @Test
    internal func `REQ-CONV-4 consonants read as themselves, and r, hw, x as ɹ, w, k`() throws {
        #expect(try Self.read("ˈ b ɛ θ ə ð ʒ ŋ ɡ f v z") == ["ˈbɛθəðʒŋɡfvz"])
        #expect(
            try Self.read("ˈ dʒ ɛ tʃ ə ʃ m l p s h j k n w t d") == ["ˈdʒɛtʃəʃmlpshjkn" + "wtd"])
        #expect(try Self.read("r ɛ d") == ["ɹɛd"])
        #expect(try Self.read("hw aɪ t") == ["waɪt"])
        #expect(try Self.read("l ɒ x") == ["lɑk"])
    }

    @Test
    internal func `REQ-CONV-4 the yod after a consonant is dropped`() throws {
        #expect(try Self.read("tj uː n") == ["tun"])
        #expect(try Self.read("dj uː k") == ["duk"])
        #expect(try Self.read("nj uː") == ["nu"])
        #expect(try Self.read("lj uː t") == ["lut"])
        #expect(try Self.read("sj uː t") == ["sut"])
        #expect(try Self.read("zj uː s") == ["zus"])
        #expect(try Self.read("θj uː z") == ["θuz"])
    }

    @Test
    internal func `D-222 the glottal stop is t before a syllabic consonant, else removed`() throws {
        #expect(try Self.read("ˈ h oʊ ʔ n̩") == ["ˈhoʊtən"])
        #expect(try Self.read("ˈ b ʌ ʔ əl") == ["ˈbʌtəl"])
        #expect(try Self.read("ˈ k ɑː ʔ ən") == ["ˈkɑtən"])
        #expect(try Self.read("ʔ aʊ m ɑː ˈ k uː ə") == ["aʊmɑˈkuə"])
        #expect(try Self.read("ˈ l ɛ ʔ _ w eɪ") == ["ˈlɛ weɪ"])
    }

    @Test
    internal func `D-187 a nasal vowel before m, n, or ŋ loses its mark`() throws {
        // Bellingham, Massachusetts.
        #expect(try Self.read("ˈ b ɛ l ɪ ŋ ˌ h æ̃ m") == ["ˈbɛlɪŋˌhæm"])
        #expect(try Self.read("ˈ k ɒ̃ n") == ["kɑn"])
        #expect(try Self.read("ˈ k ɒ̃ . m ə") == ["ˈkɑmə"])
        #expect(try Self.read("ˌ m ɒ̃ ˈ b l ɒ̃") == ["ˌmɑnˈblɑn"])
        #expect(try Self.read("ɒ̃ ˈ ʒ uː") == ["ɑnˈʒu"])
    }

    @Test
    internal func `D-216 unmarked one-syllable words of a Wikipedia name are each stressed`() throws
    {
        #expect(try Self.read("h ʊ n _ s ɛ n") == ["ˈhʊn ˈsɛn"])
        #expect(try Self.read("h ʊ n") == ["hʊn"])
        // A word of more syllables without a mark still rejects (REQ-IPA-6).
        #expect(Self.error("h ʊ n _ s ɛ n ə") == .invalid(.noPrimaryStress))
        // A mark anywhere leaves the others as they are.
        #expect(try Self.read("h ʊ n _ ˈ s ɛ n") == ["hʊn ˈsɛn"])
    }

    @Test
    internal func `REQ-CONV-4 length marks are dropped and ɒ is ɑ`() throws {
        #expect(try Self.read("s iː") == ["si"])
        #expect(try Self.read("s uː") == ["su"])
        #expect(try Self.read("p ɑː") == ["pɑ"])
        #expect(try Self.read("l ɔː") == ["lɔ"])
        #expect(try Self.read("l ɒ t") == ["lɑt"])
    }

    @Test
    internal func `REQ-CONV-4 vowels that are American read as themselves`() throws {
        #expect(try Self.read("ˈ æ ɛ ɪ ʊ ʌ ə") == ["ˈæɛɪʊʌə"])
        #expect(try Self.read("ˈ eɪ aɪ aʊ oʊ ɔɪ i u") == ["ˈeɪaɪaʊoʊɔɪiu"])
        #expect(try Self.read("ˈ h æ p i") == ["ˈhæpi"])
        #expect(try Self.read("ˈ b ɒ t əl") == ["ˈbɑtəl"])
        #expect(try Self.read("ˈ b ʌ t ən") == ["ˈbʌtən"])
        #expect(try Self.read("ˈ b ɒ t əm") == ["ˈbɑtəm"])
    }

    @Test
    internal func `REQ-CONV-4 the r-colored vowels`() throws {
        #expect(try Self.read("k ɑːr") == ["kɑɹ"])
        #expect(try Self.read("n ɔːr θ") == ["nɔɹθ"])
        #expect(try Self.read("ˈ m ɒr əl") == ["ˈmɔɹəl"])
        #expect(try Self.read("ˈ m ær i") == ["ˈmɛɹi"])
        #expect(try Self.read("ˈ m ɛr i") == ["ˈmɛɹi"])
        #expect(try Self.read("ˈ m ɛər i") == ["ˈmɛɹi"])
        #expect(try Self.read("ˈ m ɪr ə") == ["ˈmɪɹə"])
        #expect(try Self.read("n ɪər") == ["nɪɹ"])
        #expect(try Self.read("ˈ k ʊr i") == ["ˈkʊɹi"])
        #expect(try Self.read("t ʊər") == ["tʊɹ"])
        #expect(try Self.read("n ɜːr s") == ["nɝs"])
        #expect(try Self.read("ˈ h ʌr i") == ["ˈhɝi"])
        #expect(try Self.read("n ɜː s") == ["nɝs"])
        #expect(try Self.read("ˈ l ɛ t ər") == ["ˈlɛtɚ"])
        #expect(try Self.read("f aɪər") == ["ˈfaɪɚ"])
        #expect(try Self.read("ˈ aʊər z") == ["ˈaʊɚz"])
        #expect(try Self.read("ˈ k ɔɪər") == ["ˈkɔɪɚ"])
    }

    @Test
    internal func `REQ-CONV-4 ɒr is ɑɹ in borrow and its kin`() throws {
        #expect(try Self.read("ˈ b ɒr oʊ", spelling: "Borrow") == ["ˈbɑɹoʊ"])
        #expect(try Self.read("ˈ s ɒr i", spelling: "sorry") == ["ˈsɑɹi"])
        #expect(try Self.read("t ə ˈ m ɒr oʊ", spelling: "tomorrow") == ["təˈmɑɹoʊ"])
        #expect(try Self.read("ˈ m ɒr oʊ", spelling: "morrow") == ["ˈmɑɹoʊ"])
        #expect(try Self.read("ˈ s ɒr oʊ", spelling: "sorrow") == ["ˈsɑɹoʊ"])
        #expect(try Self.read("ˈ b ɒr oʊ", spelling: "Barrow") == ["ˈbɔɹoʊ"])
    }

    @Test
    internal func `D-366 the words where ɒr is ɑɹ are an exact list`() throws {
        // A spelling that only holds one of the five keeps ɔɹ.
        #expect(
            try Self.read("t ə ˈ m ɒr oʊ ˌ l æ n d", spelling: "Tomorrowland")
                == ["təˈmɔɹoʊˌlænd"])
        #expect(try Self.read("ˈ b ɒr oʊ ɪ ŋ", spelling: "borrowing") == ["ˈbɔɹoʊɪŋ"])
    }

    @Test
    internal func `REQ-CONV-4 juː, jʊər, and the nasal vowels`() throws {
        #expect(try Self.read("ˈ m juː z ɪ k") == ["ˈmjuzɪk"])
        #expect(try Self.read("p jʊər") == ["pjʊɹ"])
        #expect(try Self.read("k ɒ̃") == ["kɑn"])
        #expect(try Self.read("s æ̃") == ["sæn"])
    }

    @Test
    internal func `D-161 the six stress tokens put the mark before the ɹ`() throws {
        #expect(try Self.read("ˌ v ɛəˈr i") == ["ˌvɛˈɹi"])
        #expect(try Self.read("ˈ v ɛəˌr i") == ["ˈvɛˌɹi"])
        #expect(try Self.read("ˌ s ɪəˈr i") == ["ˌsɪˈɹi"])
        #expect(try Self.read("ˈ s ɪəˌr i") == ["ˈsɪˌɹi"])
        #expect(try Self.read("ˌ t ʊəˈr i") == ["ˌtʊˈɹi"])
        #expect(try Self.read("ˈ t ʊəˌr i") == ["ˈtʊˌɹi"])
    }

    @Test
    internal func `D-161 aliases read as their symbols`() throws {
        #expect(try Self.read("' p i: b @ d i") == ["ˈpibədi"])
        #expect(try Self.read("\" k aI t") == ["kaɪt"])
        #expect(try Self.read("% m ɛ t r ' oʊ-") == ["ˌmɛˈtɹoʊ"])
        #expect(try Self.read("ˈ h ʌ r i") == ["ˈhɝi"])
    }

    @Test
    internal func `D-161 word spaces, boundaries, and breaks`() throws {
        #expect(try Self.read("d ə _ ˈ m ɔɪ n") == ["də ˈmɔɪn"])
        #expect(try Self.read("d ə nbsp ˈ m ɔɪ n") == ["də ˈmɔɪn"])
        #expect(try Self.read("d ə &nbsp; ˈ m ɔɪ n") == ["də ˈmɔɪn"])
        #expect(try Self.read("ˈ d r ɔː . ɪ ŋ") == ["ˈdɹɔ.ɪŋ"])
        #expect(try Self.read("ˈ k ɔːr t # ʃ ɪ p ! !! ‖ ·") == ["ˈkɔɹt.ʃɪp"])
    }

    @Test
    internal func `D-161 variants are split at the comma and underscore`() {
        let parameters = ["ˈ", "ɒr", "ɪ", "ɡ", "ən", " ,_ ", "-", "ɡ", "ɒ", "n", ""]
        #expect(
            WikipediaReader.variants(of: parameters)
                == [["ˈ", "ɒr", "ɪ", "ɡ", "ən"], ["-", "ɡ", "ɒ", "n"]])
        #expect(WikipediaReader.variants(of: ["k", "ɒ", "tʃ"]) == [["k", "ɒ", "tʃ"]])
    }

    @Test
    internal func `D-161 a variant with a hyphen or dots anywhere is partial`() {
        #expect(Self.error("- ɡ ɒ n") == .partialPronunciation)
        #expect(Self.error("k ɑːr ˈ -") == .partialPronunciation)
        #expect(Self.error("ɛ m - dʒ i") == .partialPronunciation)
        #expect(Self.error("ˈ k ɔː l – t ɪ") == .partialPronunciation)
        #expect(Self.error("ˈ p ɛ ... t ər") == .partialPronunciation)
    }

    @Test
    internal func `D-161 optional parts give readings, at most P-CONV-1`() throws {
        #expect(try Self.read("( j ) uː") == ["ju", "u"])
        #expect(try Self.read("ˈ k ɑː ( t ) s") == ["kɑts", "kɑs"])
        #expect(Self.error("( p ) ( t ) ( k ) ʌ") == .tooManyReadings(8))
        #expect(Self.error("( j uː") == .malformedOptionalPart)
        #expect(Self.error("( ) uː") == .malformedOptionalPart)
        #expect(Self.error("( ( j ) ) uː") == .malformedOptionalPart)
    }

    @Test
    internal func `D-402 an optional y after t, d, n and the like is not said`() throws {
        // Massachusetts: `tʃ|(|j|)|uː` was read with the y first.
        #expect(try Self.read("m æ s ə ˈ tʃ ( j ) uː s ɪ t s") == ["mæsəˈtʃusɪts"])
        #expect(try Self.read("ˈ t ( j ) uː l ə") == ["ˈtulə"])
        #expect(try Self.read("ˈ n ( j ) ʊər ə") == ["ˈnʊɹə"])
        // After other consonants, or before another vowel, both readings stay.
        #expect(try Self.read("ˈ b ( j ) uː l ər") == ["ˈbjulɚ", "ˈbulɚ"])
        #expect(try Self.read("ˈ s ɒ n ( j ) ə") == ["ˈsɑnjə", "ˈsɑnə"])
        // A longer optional part is not only the y.
        #expect(try Self.read("ˈ t ( j uː ) ʌ k") == ["ˈtjuʌk", "tʌk"])
    }

    @Test
    internal func `D-161 a symbol outside the module rejects the variant`() {
        #expect(Self.error("q ʌ k") == .unreadableSymbol("q"))
        #expect(Self.error("US k ʌ k") == .unreadableSymbol("US"))
        #expect(Self.error("# .") == .invalid(.empty))
    }

    @Test
    internal func `D-163 a local pronunciation keeps ær and ʌr apart`() throws {
        let local = IPAForm.keepingVowelsBeforeR
        #expect(try Self.read("ˈ h ær i", form: local) == ["ˈhæɹi"])
        #expect(try Self.read("ˈ m ʌr i", form: local) == ["ˈmʌɹi"])
        #expect(try Self.read("ˈ p ɛər b l ɒ s əm", form: local) == ["ˈpɛɹblɑsəm"])
        #expect(try Self.read("ˈ h ær i") == ["ˈhɛɹi"])
    }

    @Test
    internal func `D-161 every symbol of the module reads or marks a part`() {
        #expect(WikipediaSymbols.canonical.count == 311)
        #expect(Set(WikipediaSymbols.canonical.values).count == 95)
    }
}
