import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of the accents that words and names get at the end of the merge, as English text writes
/// them (REQ-MRG-8, D-508, D-512).
internal struct AccentStepTests {
    /// A native form of a test: its language's code, its spelling if it is not the entry's own, and
    /// its sound.
    private typealias Form = NativeFormsTests.Form

    /// How rare the words of the list are, in centibels.
    private static let list = [
        // At the margin of P-MRG-4, and just past it.
        "cafe": 100, "café": 160, "facade": 100, "façade": 161,
        "erdos": 400, "erdős": 460, "lopez": 400, "lópez": 461, "andre": 400, "andré": 460,
        // As often as the plain one, and less often.
        "sauteed": 300, "sautéed": 300, "seance": 300, "séance": 301,
        // Two accented spellings, both frequent.
        "electricite": 500, "electricité": 490, "électricité": 540,
        "estadio": 500, "estádio": 490, "comite": 500, "comité": 490, "resume": 100, "was": 1,
        "strapac": 700, "nestle": 400,
        // Another language writes the plain one: at the smaller margin, and just past it.
        "jurgen": 600, "jürgen": 630, "nino": 570, "niño": 601,
        "nestlé": 380,
    ]

    /// The list as the merge knows it, the most frequent word first.
    private static let common: CommonSpellings = {
        let words = list.sorted { ($0.value, $0.key) < ($1.value, $1.key) }
        return CommonSpellings(words: words.map(\.key), rarities: words.map(\.value))
    }()

    /// Makes an entry.
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - kind: The kind.
    ///   - forms: Its native forms.
    ///   - sense: The sense, for one use of a split word.
    /// - Returns: The entry.
    /// - Throws: `EntryError`.
    private static func entry(
        _ spelling: String, _ kind: EntryKind, _ forms: [Form] = [], sense: [PronunciationTag] = []
    ) throws -> Entry {
        let american = try Pronunciation.reviewers("kæˈfeɪ")
        let natives = try forms.map { form in
            try Pronunciation(
                ipa: form.ipa,
                language: try #require(LanguageTag(form.code)),
                label: .original,
                sources: [PipelineConstants.wikidata],
                confidence: 0.5,
                written: form.written.map { NativeSpelling($0) }
            )
        }
        return try Entry(
            spelling: spelling, kind: kind, pronunciations: [american] + natives, sense: sense)
    }

    /// What the step makes of entries.
    ///
    /// - Parameters:
    ///   - entries: The entries, as the steps before it leave them.
    ///   - sources: The spellings that sources give, each a record of its own, by kind.
    ///   - language: The language of a native form that each record has, if any.
    ///   - rank: The rank of WAS among the last names of the Census, if it is there.
    /// - Returns: The entries, and the step.
    /// - Throws: An error of the merge.
    private static func apply(
        _ entries: [Entry],
        sources: [(EntryKind, [String])] = [],
        language: String? = nil,
        rank: Int? = nil
    ) throws -> ([Entry], AccentStep) {
        let native = language.flatMap(LanguageTag.init).map { tag in
            RecordPronunciation(ipa: "wa", language: tag, label: .original)
        }
        var names = NameLists(
            surnames: rank.map { [NameListEntry(name: "WAS", rank: $0)] } ?? [], givenNames: [])
        names.commonSpellings = common
        let drafts = try sources.map { kind, spellings in
            let units = try MergeFixture.units(
                spellings.enumerated().map { place, spelling in
                    MergeFixture.make(
                        place == 0 ? "wikipedia" : "wiktionary",
                        try Record(
                            spelling: spelling,
                            kind: kind,
                            pronunciations: [RecordPronunciation(ipa: "kæˈfeɪ")]
                                + [native].compactMap(\.self)))
                })
            return try EntryDraft(
                entryID: EntryID(
                    mergeKey: SpellingKeys.mergeKey(spellings[0]), kind: kind, context: ""),
                units: units,
                names: names)
        }
        var step = AccentStep(drafts: drafts, entries: entries, names: names)
        return (try step.apply(to: entries), step)
    }

    @Test(arguments: [
        // A source gives the accent, and it is at least a quarter as frequent, or not quite.
        ("cafe", ["cafe", "café"], "café"), ("facade", ["facade", "façade"], "facade"),
        // No source gives it: only one that is as frequent as the plain spelling.
        ("sauteed", ["sauteed"], "sautéed"), ("seance", ["seance"], "seance"),
        ("cafe", ["cafe"], "cafe"),
        // The list leaves open which accents are right, or lacks the word.
        ("electricite", ["electricite"], "electricite"), ("naive", ["naive", "naïve"], "naive"),
        // One of the words that stay plain all the same.
        ("estadio", ["estadio", "estádio"], "estadio"),
    ])
    internal func `REQ-MRG-8 a word gets the accent that English text gives it (D-508)`(
        word: String, sources: [String], written: String
    ) throws {
        let (entries, step) = try Self.apply(
            [try Self.entry(word, .word)], sources: [(.word, sources)])
        #expect(entries.map(\.spelling) == [written])
        #expect(step.changes.map(\.spelling) == (word == written ? [] : [written]))
    }

    @Test
    internal func `REQ-MRG-8 a word keeps its spelling beside one that has the accent (D-508)`()
        throws
    {
        let sources: [(EntryKind, [String])] = [(.word, ["cafe", "café"])]
        // An entry of its own has the accent already.
        let both = [try Self.entry("cafe", .word), try Self.entry("café", .word)]
        #expect(try Self.apply(both, sources: sources).0 == both)
        // Its own language writes it plain.
        let own = try Self.entry("comite", .word, [Form(code: "la", ipa: "koˈmite")])
        #expect(try Self.apply([own]).0 == [own])
        #expect(try Self.apply([try Self.entry("comite", .word)]).0.map(\.spelling) == ["comité"])
        // A capital, or another kind: no everyday word.
        let others = [try Self.entry("Cafe", .word), try Self.entry("Nestle", .brand)]
        #expect(try Self.apply(others, sources: sources).0 == others)
    }

    @Test
    internal func `REQ-MRG-8 an accent tells one use of a split word from the others (D-508)`()
        throws
    {
        let verb = try Self.entry("resume", .word, sense: [.verb])
        let noun = try Self.entry(
            "resume", .word, [Form(code: "fr", written: "résumé", ipa: "ʁezyme")], sense: [.noun])
        let (entries, step) = try Self.apply([verb, noun])
        #expect(entries.map(\.spelling) == ["resume", "résumé"])
        // The native form is the entry's own spelling now, so it says only its sound.
        #expect(entries.last?.pronunciations.last?.written == nil)
        #expect(entries.last?.pronunciations.last?.ipa == "ʁezyme")
        #expect(step.changes.map(\.reason) == [.splitWord])
        // Both uses come from the accented word: it tells nothing apart.
        let other = try Self.entry(
            "resume", .word, [Form(code: "fr", written: "résumé")], sense: [.verb])
        #expect(try Self.apply([other, noun]).0 == [other, noun])
    }

    @Test(
        arguments: [
            ("Erdos", Form(code: "hu", written: "Erdős", ipa: "ˈɛrdøːʃ"), "Erdős"),
            ("Lopez", Form(code: "es", written: "López"), "Lopez"),
            // Not the brand's: no source gives the name an accent.
            ("Nestle", Form(code: "de", ipa: "ˈnɛstlə"), "Nestle"),
            // The list lacks one of them, or both: the plain one is what English text has.
            ("López", Form(code: "es", ipa: "ˈlopes"), "Lopez"),
            ("André", Form(code: "fr", ipa: "ɑ̃dʁe"), "André"),
            ("Strapáč", Form(code: "sk", ipa: "ˈstrapaːtʃ"), "Strapac"),
            ("Žďárský", Form(code: "cs"), "Žďárský"),
        ])
    internal func `REQ-MRG-8 a name has its accent as English text writes it (D-512)`(
        name: String, form: NativeFormsTests.Form, written: String
    ) throws {
        let (entries, _) = try Self.apply([try Self.entry(name, .name, [form])])
        let entry = try #require(entries.first)
        #expect(entry.spelling == written)
        // The native line says the spelling that the title lost, and leaves out the title's own.
        let native = try #require(entry.pronunciations.last)
        let own = form.written ?? name
        #expect(
            native.written?.text
                == (own == written ? nil : form.written ?? (name == written ? nil : name)))
    }

    @Test(arguments: [("Jurgen", "Jürgen", "Jürgen"), ("Nino", "Niño", "Nino")])
    internal func `REQ-MRG-8 a name that is plain in another language is two names (D-512)`(
        name: String, accented: String, written: String
    ) throws {
        let own = Form(code: "sl", ipa: "ˈnino")
        let form = Form(code: "es", written: accented)
        #expect(try Self.apply([try Self.entry(name, .name, [form])]).0[0].spelling == accented)
        #expect(
            try Self.apply([try Self.entry(name, .name, [form, own])]).0[0].spelling == written)
        // What another script writes says nothing of the accent.
        let other = Form(code: "ka", written: "ნინო")
        #expect(
            try Self.apply([try Self.entry(name, .name, [form, other])]).0[0].spelling == accented)
    }

    @Test
    internal func `REQ-MRG-8 a name that gets an ñ keeps no form of another script (D-521)`() throws
    {
        let spanish = Form(code: "es", written: "Niño", ipa: "ˈniɲo")
        let forms = [Form(code: "ja", written: "二乃"), spanish]
        let entry = try #require(try Self.apply([try Self.entry("Nino", .name, forms)]).0.first)
        #expect(entry.spelling == "Niño")
        #expect(entry.pronunciations.map(\.language.code) == ["en-US", "es"])
        // Another accent can be missing in a romanization: *Jürgen* keeps its Greek form.
        let greek = [Form(code: "el", written: "Γιούργκεν"), Form(code: "de", written: "Jürgen")]
        let other = try #require(try Self.apply([try Self.entry("Jurgen", .name, greek)]).0.first)
        #expect(other.pronunciations.map(\.language.code) == ["en-US", "el", "de"])
    }

    @Test
    internal func `REQ-MRG-8 a name whose letters are an everyday word keeps its accent (D-512)`()
        throws
    {
        // D-455 wrote the Polish *Wąs* plain before the review, which took it for the word.
        let name = try SpellingReviewFixture.entry("Was", .name, [("wʌz", ["generated"])])
        let word = try SpellingReviewFixture.entry("was", .word, [("wʌz", ["cmudict"])])
        let (entries, step) = try Self.apply([word, name], sources: [(.name, ["Wąs"])])
        #expect(entries.map(\.spelling) == ["was", "Wąs"])
        // Its sound is what it was before the review, too.
        #expect(entries.last?.firstSound?.ipa == "kæˈfeɪ")
        #expect(step.changes.map(\.reason) == [.everydayWord])
        #expect(step.respelled(["was": "Was"]) == ["was": "Wąs"])
        #expect(step.respelled(["was": "was"]) == ["was": "was"])
        // Of two entries with the old spelling the first one's is shown.
        let person = try SpellingReviewFixture.entry(
            "Was", .person, [("wʌz", ["wikipedia"])], context: "Don Was", detail: nil)
        for (names, shown) in [([name, person], "Wąs"), ([person, name], "Was")] {
            let (_, other) = try Self.apply([word] + names, sources: [(.name, ["Wąs"])])
            #expect(other.respelled(["was": "Was"]) == ["was": shown])
        }
        // One that has its accent keeps it, however rare the list has it.
        let own = try Self.entry("Wąs", .name)
        #expect(try Self.apply([word, own]).0 == [word, own])
    }

    @Test
    internal func `REQ-MRG-8 a name that Americans bear keeps the plain spelling (D-512)`() throws {
        // The reviewers were shown "Was" and said how Americans of that name say it.
        let word = try SpellingReviewFixture.entry("was", .word, [("wʌz", ["cmudict"])])
        let other = try SpellingReviewFixture.entry("Was", .name, [("wʌz", ["generated"])])
        let same = try SpellingReviewFixture.entry("Was", .name, [("kæˈfeɪ", ["generated"])])
        let spelled = { (name: Entry, rank: Int?) in
            try Self.apply([word, name], sources: [(.name, ["Wąs"])], rank: rank).0[1].spelling
        }
        let rare = PipelineConstants.plainSurnameRank + 1
        #expect(try spelled(other, rare) == "Was")
        #expect(try spelled(other, nil) == "Wąs")
        // They left the sound that was asked for *Wąs*: it is that name.
        #expect(try spelled(same, rare) == "Wąs")
        // P-MRG-4: but not where it is one of the most common last names.
        #expect(try spelled(same, PipelineConstants.plainSurnameRank) == "Was")
    }

    @Test
    internal func `REQ-MRG-8 a name that English text writes plain stays so (D-512)`() throws {
        let word = try SpellingReviewFixture.entry("was", .word, [("wʌz", ["cmudict"])])
        let name = try SpellingReviewFixture.entry("Was", .name, [("wʌz", ["generated"])])
        // A source has it plain, as *Phoebe* beside *Phœbe*.
        let two = try Self.apply([word, name], sources: [(.name, ["Wąs", "Was"])]).0
        #expect(two.map(\.spelling) == ["was", "Was"])
        // Chinese, Japanese, and Vietnamese names lose their marks in English: *Hai*, *Koji*.
        for (language, spelling) in [("zh", "Wás"), ("ja", "Wās"), ("vi", "Wạs"), ("tr", "Wäs")] {
            let sources: [(EntryKind, [String])] = [(.name, [spelling])]
            let entries = try Self.apply([word, name], sources: sources, language: language).0
            #expect(entries.map(\.spelling) == ["was", language == "tr" ? spelling : "Was"])
        }
    }

    @Test(arguments: [
        ("Xiù", "zh", "Xiu"), ("Lǚ", "zh", "Lü"), ("Wēiwēi", "zh", "Weiwei"),
        // Not Chinese alone, or no pinyin.
        ("Zé", "pt", "Zé"), ("Thảo", "vi", "Thảo"), ("Kráľ", "zh", "Kráľ"),
    ])
    internal func `REQ-MRG-8 a Chinese name has no tone marks (D-512)`(
        name: String, language: String, written: String
    ) throws {
        let entry = try Self.entry(name, .name, [Form(code: language, written: "秀")])
        #expect(try Self.apply([entry]).0.map(\.spelling) == [written])
    }

    @Test
    internal func `REQ-MRG-8 other letters say nothing of a Chinese name's marks (D-512)`() throws {
        let chinese = Form(code: "zh", written: "海")
        let forms = [chinese, Form(code: "uk", written: "Гай"), Form(code: "ko", written: "하이")]
        let name = try Self.entry("Hǎi", .name, forms)
        #expect(try Self.apply([name]).0.map(\.spelling) == ["Hai"])
        // A language that writes it with the mark has it too.
        for form in [Form(code: "pt", ipa: "ˈaj"), Form(code: "pt", written: "Hái")] {
            let other = try Self.entry("Hǎi", .name, [chinese, form])
            #expect(try Self.apply([other]).0 == [other])
        }
    }

    @Test
    internal func `REQ-MRG-8 a name has none of a library's ties (D-521)`() throws {
        let entry = try Self.entry("Li\u{FE20}u\u{FE21}ben", .name)
        #expect(try Self.apply([entry]).0.map(\.spelling) == ["Liuben"])
    }

    @Test
    internal func `REQ-OUT-2 the changed spellings are listed, each with its reason`() throws {
        let (_, step) = try Self.apply(
            [try Self.entry("cafe", .word)], sources: [(.word, ["cafe", "café"])])
        #expect(
            AccentChange.text(step.changes)
                == "kind\tbefore\tnow\twhy\nword\tcafe\tcafé\ta source has it, and it is common\n")
    }
}
