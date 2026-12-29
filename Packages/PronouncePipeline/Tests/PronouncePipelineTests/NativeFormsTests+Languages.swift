import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of which languages a name's native line shows, and of the forms that belong to another
/// name (REQ-MRG-13, D-515, D-521).
extension NativeFormsTests {
    /// The records of one name: how the AI says it and in which language, and what Wikidata has.
    ///
    /// - Parameters:
    ///   - name: The name.
    ///   - generated: The AI's native form.
    ///   - known: Wikidata's.
    /// - Returns: The records.
    /// - Throws: `RecordError`.
    private static func answered(_ name: String, _ generated: Form, _ known: [Form]) throws
        -> [SourcedRecord]
    {
        [
            try record("generated", name, ["dʒɑn"], [generated]),
            try record("wikidata", name, [], known),
        ]
    }

    /// The record of a Wiktionary section of another language, which makes no entry.
    ///
    /// - Parameters:
    ///   - name: The name.
    ///   - forms: Its forms.
    /// - Returns: The record.
    /// - Throws: `RecordError`.
    private static func section(_ name: String, _ forms: [Form]) throws -> SourcedRecord {
        var section = try record("wiktionary", name, [], forms)
        section.isNativeForm = true
        return section
    }

    @Test
    internal func `REQ-MRG-13 the language that the AI's sound was made from comes first (D-515)`()
        throws
    {
        let turkish = Form(code: "tr", ipa: "dʒɑn")
        let vietnamese = Form(code: "vi", written: "Cấn")
        let records = try Self.answered("Can", turkish, [vietnamese])
        #expect(try Self.forms(records, "Can") == ["tr - - dʒɑn", "vi Cấn -"])
        // With four languages, its own is still one of the three.
        let others = ["da", "nl", "sv"].map { Form(code: $0, written: "Cán") }
        #expect(
            try Self.forms(try Self.answered("Can", turkish, others), "Can").map { $0.prefix(2) }
                == ["tr", "da", "nl"])
        // A source has the language too: its spelling stands, with the AI's sound.
        let both = try Self.answered(
            "Can", turkish, [vietnamese, Form(code: "tr", written: "Çan")])
        #expect(try Self.forms(both, "Can") == ["tr Çan - dʒɑn", "vi Cấn -"])
        // A source says the name in American English: the AI's language gives way as ever (D-481).
        let said = try Self.record("wikipedia", "Can", ["kæn"], [])
        #expect(try Self.forms(records + [said], "Can") == ["vi Cấn -"])
    }

    @Test
    internal func `REQ-MRG-13 of many languages those of which most is known stay (D-521)`() throws
    {
        let american = try Self.record("wikipedia", "Robles", ["ˈɹoʊbəls"], [])
        // None of them has a place in Wikidata; in the order that they had before.
        let natives = try Self.section(
            "Robles",
            [
                Form(code: "ceb", written: "Róbles"), Form(code: "hil", written: "Róbles"),
                Form(code: "ilo", written: "Róbles"),
                Form(code: "pam", written: "Róbles", ipa: "ˈroblɛs"),
                Form(code: "es", ipa: "ˈroβles"),
            ])
        #expect(
            try Self.forms([american, natives], "Robles").map { $0.prefix(3) }
                == ["pam", "es ", "ceb"])
        // The own spelling's sound counts for more where only one of the two has room.
        let few = try Self.section(
            "Robles",
            ["pam", "tl", "ilo"].map { Form(code: $0, written: "Róbles", ipa: "ˈroblɛs") }
                + [Form(code: "es", ipa: "ˈroβles")])
        #expect(
            Set(try Self.forms([american, few], "Robles").map { $0.prefix(3) })
                == ["es ", "ilo", "pam"])
        // Where they all fit, a sound of another spelling keeps its place: *García*, then *Garcia*.
        let two = try Self.section(
            "Robles",
            [Form(code: "es", written: "Róbles", ipa: "ˈroβles"), Form(code: "pt", ipa: "ˈʁɔblis")])
        #expect(
            try Self.forms([american, two], "Robles").map { $0.prefix(2) } == ["es", "pt"])
        // Wikidata's count of bearers comes before what is known.
        let counted = try Self.record(
            "wikidata", "Robles", [], [Form(code: "ilo", written: "Róbles")])
        #expect(
            try Self.forms([american, natives, counted], "Robles").map { $0.prefix(3) }
                == ["ilo", "pam", "es "])
    }

    @Test
    internal func `REQ-MRG-13 the AI's sound that belongs to no one spelling is left out (D-521)`()
        throws
    {
        let sound = Form(code: "zh", written: "慧", ipa: "xweɪ̯˥˩")
        let two = [Form(code: "zh", written: "晖"), Form(code: "zh", written: "惠")]
        let hui = try Self.answered("Hui", sound, two)
        #expect(try Self.forms(hui, "Hui") == ["zh 晖 -", "zh 惠 -"])
        // Beside one spelling it is that one's, and a source's own loose sound stays.
        let one = try Self.answered("Hui", sound, [two[1]])
        #expect(try Self.forms(one, "Hui") == ["zh 惠 - xweɪ̯˥˩"])
        let sourced = try Self.section("Hui", [Form(code: "zh", ipa: "xweɪ̯˥˩")])
        let american = try Self.record("wikipedia", "Hui", ["hweɪ"], [])
        let known = try Self.record("wikidata", "Hui", [], two)
        #expect(try Self.forms([american, sourced, known], "Hui").count == 3)
    }

    @Test(arguments: [
        // Its own accent, an apostrophe that parts syllables or begins a last s, and a hyphen after
        // one letter part a name from the one without them.
        ("Wojtyła", "pl", "Wojtyla", "Wojtyla", false), ("Phúc", "vi", "Phục", "Phục", false),
        ("Alexi's", "fr", "Alexis", "Alexis", false), ("Xi'an", "zh", "Xian", "宪", false),
        ("A-line", "fr", "Aline", "Aline", false), ("Käki", "ja", "Kaki", "加来", false),
        // The same name written otherwise.
        ("T'ang", "zh", "Tang", "唐", true), ("O'Campo", "es", "Ocampo", "Ocampo", true),
        ("Abu-Bakr", "ar", "Abu Bakr", "أبو بكر", true), ("Jose", "es", "José", "José", true),
        ("Wojtyła", "pl", "wojtyła", "WOJTYŁA", true),
        // Pinyin's marks of tone are no letters, but its two dots are.
        ("Lǚ", "zh", "Lu", "卢", false),
        // In another script the spelling is a romanization, whose marks of stress count for
        // nothing.
        ("Čajkovskij", "ru", "Čajkóvskij", "Чайковский", true),
        ("Ömer", "he", "Omer", "עומר", false),
    ])
    internal func `REQ-MRG-13 a name takes no form of another that a mark parts from it (D-521)`(
        name: String, language: String, record: String, written: String, isForm: Bool
    ) throws {
        let own = try Self.record("wikipedia", name, ["dʒɑn"], [])
        let other = try Self.record(
            "wikidata", record, [], [Form(code: language, written: written, ipa: "a")])
        let result = try MergeFixture.merge([own, other])
        let entry = try #require(MergeFixture.entry(result, name, .name))
        let forms = entry.pronunciations.filter { !$0.language.isAmericanEnglish }
        #expect(forms.count == (isForm ? 1 : 0))
        #expect(result.nativesLeftOut.ofOtherName == (isForm ? 0 : 1))
    }

    @Test
    internal func `REQ-MRG-13 pinyin's marks of tone part no name from its form (D-521)`() throws {
        let own = try Self.record("wikipedia", "Zōngyí", ["dʒɑn"], [])
        let form = try Self.record("wikidata", "Zongyi", [], [Form(code: "zh", written: "宗义")])
        // REQ-MRG-8: its only form being Chinese, it loses the marks, too.
        #expect(try Self.forms([own, form], "Zongyi") == ["zh 宗义 -"])
    }

    @Test
    internal func `REQ-MRG-13 a name that the review added gets its native forms too (D-521)`()
        throws
    {
        let merger = Merger(names: MergeFixture.names, wordRanks: [:])
        let placer = try merger.nativePlacer(of: [
            Self.record("wikidata", "Kang", [], [Form(code: "zh", written: "康")]),
            Self.record("wikipedia", "Kang", ["kɑŋ"], []),
        ])
        let added = try SpellingReviewFixture.entry("Kang", .name, [("kɑŋ", ["generated"])])
        let person = try SpellingReviewFixture.entry(
            "Kang", .person, [("kɑŋ", ["wikipedia"])], context: "Dong-suk Kang", detail: nil)
        let accents = AccentStep(drafts: [], entries: [added, person], names: MergeFixture.names)
        let told = try merger.settlingNativeForms(
            of: placer, in: [added, person], drafts: [], accents: accents)
        #expect(told.entries[0].pronunciations.map(\.language.code) == ["en-US", "zh"])
        #expect(told.entries[0].pronunciations.last?.written?.text == "康")
        #expect(told.entries[0].pronunciations.last?.label == .original)
        #expect(told.entries[1] == person)
    }

    @Test
    internal func `REQ-MRG-13 the review knows a name by the forms it had before D-515 (D-521)`()
        throws
    {
        // Its accepted answers were given to such lines, and hold only while these are the same.
        let records = try Self.answered(
            "Can", Form(code: "tr", ipa: "dʒɑn"), [Form(code: "vi", written: "Cấn")])
        let units = try MergeFixture.units(records)
        let codes = { (view: NativeForms.View) in
            NativeForms(of: units, spelling: "Can", kind: .name, view: view).merged
                .map(\.language.code)
        }
        #expect(codes(.review) == ["vi"])
        #expect(codes(.card) == ["tr", "vi"])
        let merger = Merger(names: MergeFixture.names, wordRanks: [:])
        var drafts = [
            try MergeFixture.draft([try Self.record("wikipedia", "Alexi's", ["dʒɑn"], [])])
        ]
        let other = try Self.record("wikidata", "Alexis", [], [Form(code: "fr", written: "Alexis")])
        let placer = try merger.nativePlacer(of: [other])
        try merger.addNativeForms(of: placer, to: &drafts)
        #expect(drafts[0].entry.pronunciations.map(\.language.code) == ["en-US", "fr"])
        let entries = drafts.map(\.entry)
        let accents = AccentStep(drafts: drafts, entries: entries, names: MergeFixture.names)
        let shown = try merger.settlingNativeForms(
            of: placer, in: entries, drafts: drafts, accents: accents)
        #expect(shown.entries[0].pronunciations.map(\.language.code) == ["en-US"])
        #expect(shown.leftOut.ofOtherName == 1)
    }

    @Test
    internal func `REQ-MRG-13 a name written plain takes the forms of its plain spelling (D-521)`()
        throws
    {
        // D-455 writes *Cháng* plain, so the forms of *Chang* are its own.
        var names = MergeFixture.names
        names.commonSpellings = CommonSpellings(words: ["chang"], rarities: [1])
        let records = [
            try Self.record("generated", "Cháng", ["tʃæŋ"], []),
            try Self.record("wikidata", "Chang", [], [Form(code: "ko", written: "창")]),
        ]
        let result = try Merger(names: names, wordRanks: [:]).merge(records)
        let entry = try #require(result.entries.first?.entry)
        #expect(entry.spelling == "Chang")
        #expect(entry.pronunciations.map(\.language.code) == ["en-US", "ko"])
    }
}
