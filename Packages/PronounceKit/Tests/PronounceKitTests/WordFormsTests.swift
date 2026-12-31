import Testing

@testable import PronounceKit

/// Tests of the entries the lookup builds (`07` §3, REQ-WF-2 to -6, D-242, D-243, D-248).
internal struct WordFormsTests {
    /// A source for the test pronunciations.
    private static let cmudict = SourceCode(rawValue: "cmudict")

    /// A Wikipedia source with a reference.
    private static let wikipedia = SourceCode(rawValue: "wikipedia")

    /// An entry of one or more American pronunciations.
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - kind: The kind.
    ///   - ipas: The pronunciations, the first labeled `common`, from CMUdict with confidence 0.8.
    /// - Returns: The entry.
    /// - Throws: `EntryError` for a broken rule.
    private static func entry(_ spelling: String, _ kind: EntryKind, _ ipas: String...)
        throws -> Entry
    {
        try Entry(
            spelling: spelling,
            kind: kind,
            pronunciations: ipas.map { ipa in
                try Pronunciation(
                    ipa: ipa,
                    language: .americanEnglish,
                    label: ipa == ipas.first ? .common : .also,
                    sources: [cmudict],
                    confidence: 0.8
                )
            })
    }

    /// The pronunciations of an inflection.
    ///
    /// - Parameters:
    ///   - base: The base entry.
    ///   - ending: The ending.
    /// - Returns: Their IPA.
    private static func inflected(_ base: Entry, _ ending: InflectionEnding) -> [String] {
        WordForms.inflection(spelling: "typed", base: base, ending: ending)?.pronunciations.map(
            \.ipa) ?? []
    }

    @Test
    internal func `REQ-WF-2 each sound class of the endings`() throws {
        #expect(Self.inflected(try Self.entry("box", .word, "bɑks"), .plural) == ["ˈbɑksɪz"])
        #expect(Self.inflected(try Self.entry("judge", .word, "dʒʌdʒ"), .plural) == ["ˈdʒʌdʒɪz"])
        #expect(Self.inflected(try Self.entry("cat", .word, "kæt"), .plural) == ["kæts"])
        #expect(Self.inflected(try Self.entry("dog", .word, "dɔɡ"), .plural) == ["dɔɡz"])
        #expect(Self.inflected(try Self.entry("want", .word, "wɑnt"), .past) == ["ˈwɑntɪd"])
        #expect(Self.inflected(try Self.entry("walk", .word, "wɔk"), .past) == ["wɔkt"])
        #expect(Self.inflected(try Self.entry("rush", .word, "ɹʌʃ"), .past) == ["ɹʌʃt"])
        #expect(Self.inflected(try Self.entry("hurry", .word, "ˈhɝi"), .past) == ["ˈhɝid"])
        #expect(Self.inflected(try Self.entry("run", .word, "ɹʌn"), .ing) == ["ˈɹʌnɪŋ"])
    }

    @Test
    internal func `REQ-WF-2 the plural's sound after every class of last sound (R3-14)`() throws {
        // s after p, t, k, f, θ.
        #expect(Self.inflected(try Self.entry("cup", .word, "kʌp"), .plural) == ["kʌps"])
        #expect(Self.inflected(try Self.entry("book", .word, "bʊk"), .plural) == ["bʊks"])
        #expect(Self.inflected(try Self.entry("cliff", .word, "klɪf"), .plural) == ["klɪfs"])
        #expect(Self.inflected(try Self.entry("myth", .word, "mɪθ"), .plural) == ["mɪθs"])
        // ɪz after s, z, ʃ, ʒ, tʃ, dʒ.
        #expect(Self.inflected(try Self.entry("bus", .word, "bʌs"), .plural) == ["ˈbʌsɪz"])
        #expect(Self.inflected(try Self.entry("buzz", .word, "bʌz"), .plural) == ["ˈbʌzɪz"])
        #expect(Self.inflected(try Self.entry("wish", .word, "wɪʃ"), .plural) == ["ˈwɪʃɪz"])
        #expect(
            Self.inflected(try Self.entry("garage", .word, "ɡəˈɹɑʒ"), .plural) == ["ɡəˈɹɑʒɪz"])
        #expect(
            Self.inflected(try Self.entry("church", .word, "tʃɝtʃ"), .plural) == ["ˈtʃɝtʃɪz"])
        #expect(Self.inflected(try Self.entry("page", .word, "peɪdʒ"), .plural) == ["ˈpeɪdʒɪz"])
    }

    @Test
    internal func `REQ-WF-2 the past's sound after every class of last sound (R3-14)`() throws {
        // ɪd after t or d.
        #expect(Self.inflected(try Self.entry("need", .word, "nid"), .past) == ["ˈnidɪd"])
        // t after p, k, f, θ, s, ʃ, tʃ.
        #expect(Self.inflected(try Self.entry("hop", .word, "hɑp"), .past) == ["hɑpt"])
        #expect(Self.inflected(try Self.entry("laugh", .word, "læf"), .past) == ["læft"])
        #expect(Self.inflected(try Self.entry("myth", .word, "mɪθ"), .past) == ["mɪθt"])
        #expect(Self.inflected(try Self.entry("kiss", .word, "kɪs"), .past) == ["kɪst"])
        #expect(Self.inflected(try Self.entry("watch", .word, "wɑtʃ"), .past) == ["wɑtʃt"])
        // d otherwise.
        #expect(Self.inflected(try Self.entry("hug", .word, "hʌɡ"), .past) == ["hʌɡd"])
    }

    @Test
    internal func `REQ-WF-2 the ending joins by phonemes, with a dot where two would merge`()
        throws
    {
        #expect(Self.inflected(try Self.entry("draw", .word, "dɹɔ"), .ing) == ["ˈdɹɔ.ɪŋ"])
        #expect(Self.inflected(try Self.entry("enter", .word, "ˈɛntɚ"), .ing) == ["ˈɛntəɹɪŋ"])
    }

    @Test
    internal func `REQ-WF-3 an inflection carries the first two American pronunciations`() throws {
        let lead = try Self.entry("lead", .word, "lid", "lɛd", "ˈlidɚ")
        #expect(Self.inflected(lead, .plural) == ["lidz", "lɛdz"])
        let built = try #require(
            WordForms.inflection(spelling: "Leads", base: lead, ending: .plural))
        #expect(built.spelling == "Leads")
        #expect(built.kind == .word)
        #expect(built.detail == "from lead")
        let first = try #require(built.pronunciations.first)
        #expect(first.label == .derived)
        #expect(first.sources == [Self.cmudict])
        #expect(abs(first.confidence - 0.72) < 1e-9)
        #expect(first.reviewed)
    }

    @Test
    internal func `D-248 an inflection keeps its base's note, sources, and references`() throws {
        let reference = SourceReference(source: Self.wikipedia, text: "Peabody, Massachusetts")
        let base = try Pronunciation(
            ipa: "ˈpiˌbɑdi",
            language: .americanEnglish,
            label: .common,
            sources: [Self.wikipedia, Self.cmudict],
            confidence: 0.9,
            note: "noun",
            references: [reference]
        )
        let built = try #require(WordForms.inflected(base, ending: .plural))
        #expect(built.ipa == "ˈpiˌbɑdiz")
        #expect(built.note == "noun")
        #expect(built.sources == [Self.wikipedia, Self.cmudict])
        #expect(built.references == [reference])
    }

    @Test
    internal func `D-243 a form built from a kept vowel before r keeps it`() throws {
        let local = try Pronunciation(
            ipa: "ˈhæɹi",
            language: .americanEnglish,
            label: .local,
            sources: [Self.cmudict],
            confidence: 0.9
        )
        let built = try #require(WordForms.inflected(local, ending: .plural))
        #expect(built.ipa == "ˈhæɹiz")
        #expect(built.keepsVowelsBeforeR)
        let plain = try Pronunciation(
            ipa: "ˈhɛɹi",
            language: .americanEnglish,
            label: .common,
            sources: [Self.cmudict],
            confidence: 0.9
        )
        #expect(WordForms.inflected(plain, ending: .plural)?.keepsVowelsBeforeR == false)
    }

    @Test
    internal func `D-242 a compound stresses its first part and makes the second secondary`()
        throws
    {
        let black = try Self.entry("black", .word, "blæk")
        let bird = try Self.entry("bird", .word, "bɝd")
        let built = try #require(
            WordForms.compound(spelling: "blackbird", first: black, second: bird))
        #expect(built.pronunciations.map(\.ipa) == ["ˈblækˌbɝd"])
        #expect(built.detail == "from black + bird")
        #expect(built.kind == .word)
        let sun = try Self.entry("sun", .word, "sʌn")
        let flower = try Self.entry("flower", .word, "ˈflaʊɚ")
        let sunflower = WordForms.compound(spelling: "sunflower", first: sun, second: flower)
        #expect(sunflower?.pronunciations.map(\.ipa) == ["ˈsʌnˌflaʊɚ"])
        let after = try Self.entry("after", .word, "ˈæftɚ")
        let life = try Self.entry("life", .word, "laɪf")
        let afterlife = WordForms.compound(spelling: "afterlife", first: after, second: life)
        #expect(afterlife?.pronunciations.map(\.ipa) == ["ˈæftɚˌlaɪf"])
    }

    @Test
    internal func `REQ-WF-6 a compound takes P-CONF-5 of its lowest part and both sources`()
        throws
    {
        let fan = try Self.entry("fan", .word, "fæn")
        let base = try Entry(
            spelling: "base",
            kind: .word,
            pronunciations: [
                try Pronunciation(
                    ipa: "beɪs",
                    language: .americanEnglish,
                    label: .common,
                    sources: [Self.wikipedia],
                    confidence: 0.5
                )
            ]
        )
        let built = try #require(WordForms.compound(spelling: "fanbase", first: fan, second: base))
        let pronunciation = try #require(built.pronunciations.first)
        #expect(abs(pronunciation.confidence - 0.35) < 1e-9)
        #expect(pronunciation.sources == [Self.cmudict, Self.wikipedia])
    }

    @Test
    internal func `D-242 every one-syllable word of a name takes the primary stress`() throws {
        let edward = try Self.entry("Ed", .name, "ɛd")
        let peabody = try Self.entry("Peabody", .name, "ˈpiˌbɑdi")
        let built = try #require(
            WordForms.name(spelling: "Ed Peabody", parts: [.word(edward), .word(peabody)]))
        #expect(built.pronunciations.map(\.ipa) == ["ˈɛd ˈpiˌbɑdi"])
        #expect(built.detail == "from Ed + Peabody")
        #expect(built.kind == .name)
        #expect(built.spelling == "Ed Peabody")
    }

    @Test
    internal func `D-248 a name of word entries only is a word`() throws {
        let red = try Self.entry("red", .word, "ɹɛd")
        let apple = try Self.entry("apple", .word, "ˈæpəl")
        let built = WordForms.name(spelling: "red apple", parts: [.word(red), .word(apple)])
        #expect(built?.kind == .word)
        #expect(built?.pronunciations.map(\.ipa) == ["ˈɹɛd ˈæpəl"])
        #expect(WordForms.name(spelling: "red", parts: [.word(red)]) == nil)
    }
}
