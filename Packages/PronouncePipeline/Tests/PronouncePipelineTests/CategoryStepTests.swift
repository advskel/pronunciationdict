import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of the category step (REQ-CAT-1, REQ-CAT-3, REQ-CAT-4, REQ-CAT-7, REQ-IDX-3, D-399).
internal struct CategoryStepTests {
    @Test
    internal func `REQ-CAT-4 a word that is really a place becomes one, the source's own`() throws {
        let state = try MergeFixture.specific(
            "wikipedia", "Massachusetts", .place, ["mæsəˈtʃusɪts"], context: "Massachusetts")
        let result = try CategoryFixture.merge(
            [try MergeFixture.word("wiktionary", "Massachusetts", ["ˌmæsəˈtʃusəts"]), state],
            "Massachusetts",
            [CategoryFixture.meaning(.place, "ˌmæsəˈtʃusəts", detail: "U.S. state")]
        )
        #expect(
            CategoryFixture.lines(result) == ["Massachusetts: place, U.S. state (AI)"])
        #expect(result.categoryCounts == CategoryCounts(spellings: 1))
    }

    @Test
    internal func `REQ-CAT-4 a main meaning the dictionary lacks is added, first`() throws {
        let result = try CategoryFixture.merge(
            [try MergeFixture.name("wiktionary", "Jordan", ["ˈdʒɔɹdən"])],
            "Jordan",
            [
                CategoryFixture.meaning(
                    .place, "ˈdʒɔɹdən", detail: "Country in the Middle East"),
                CategoryFixture.meaning(.name, "ˈdʒɔɹdən"),
            ]
        )
        #expect(
            CategoryFixture.lines(result) == [
                "Jordan: place, Country in the Middle East (AI)",
                "Jordan: name, surname and given name",
            ])
        let place = try #require(result.entries.first?.entry)
        #expect(place.pronunciations.first?.sources.map(\.rawValue) == ["wiktionary"])
        // REQ-IDX-2: the name's rank still gives the key its popularity.
        #expect(result.searchKeys.map(\.popularity) == [255])
    }

    @Test
    internal func `REQ-CAT-4 each meaning takes its own sound and its own capitals`() throws {
        let result = try CategoryFixture.merge(
            [
                try MergeFixture.tagged(
                    "cmudict", "polish", [("ˈpɑlɪʃ", [.verb]), ("ˈpoʊlɪʃ", [.adjective])]),
                try MergeFixture.name("wiktionary", "Polish", ["ˈpoʊlɪʃ"]),
            ],
            "polish",
            [
                CategoryFixture.meaning(.word, "ˈpɑlɪʃ"),
                CategoryFixture.meaning(.language, "ˈpoʊlɪʃ", spelling: "Polish"),
            ]
        )
        #expect(
            CategoryFixture.lines(result) == [
                "polish: word", "Polish: language", "Polish: name, surname",
            ])
        let language = try #require(MergeFixture.entry(result, "Polish", .language))
        #expect(language.pronunciations.map(\.ipa) == ["ˈpoʊlɪʃ"])
        // REQ-MRG-6: only a word notes parts of speech.
        #expect(language.pronunciations.first?.note == nil)
    }

    @Test
    internal func `REQ-CAT-4 the answer's capitals are taken where no source gives any`() throws {
        let records = [
            try MergeFixture.word("cmudict", "nyquil", ["ˈnaɪkwɪl"]),
            try MergeFixture.word("cmudict", "serbs", ["sɝbz"]),
            try MergeFixture.word("wiktionary", "lead", ["lid"]),
        ]
        let answers = [
            ("NyQuil", EntryKind.medicine, "ˈnaɪkwɪl"), ("Serbs", .word, "sɝbz"),
            ("LEAD", .word, "lid"),
        ]
        .map { spelling, kind, ipa in
            SpellingCategories(
                key: SpellingKeys.mergeKey(spelling),
                spelling: spelling,
                meanings: [CategoryFixture.meaning(kind, ipa)]
            )
        }
        let result = try CategoryFixture.merge(records, CategoryFixture.Given(spellings: answers))
        // A word that a source with capitals spells keeps its own.
        #expect(
            Set(CategoryFixture.lines(result)) == ["NyQuil: medicine", "Serbs: word", "lead: word"])
    }

    @Test
    internal func `REQ-CAT-4 an answer whose sound is gone applies to the first, and is counted`()
        throws
    {
        let result = try CategoryFixture.merge(
            [try MergeFixture.word("wiktionary", "Boston", ["ˈbɔstən"])],
            "Boston",
            [CategoryFixture.meaning(.place, "ˈbɑstən")]
        )
        #expect(CategoryFixture.lines(result) == ["Boston: place"])
        #expect(result.categoryCounts == CategoryCounts(spellings: 1, staleSounds: 1))
    }

    @Test
    internal func `REQ-CAT-1 a list decides its own AI answers`() throws {
        var given = CategoryFixture.Given()
        given.evidence.lists = [
            ExactText("laderach"): ListCategory(
                kind: .brand, detail: "Swiss chocolate manufacturer"),
            ExactText("humira"): ListCategory(kind: .medicine, detail: nil),
        ]
        let result = try CategoryFixture.merge(
            [
                try MergeFixture.word("generated", "Läderach", ["ˈlɛdəˌɹɑk"]),
                try MergeFixture.word("generated", "Humira", ["hjuˈmɪɹə"]),
                try MergeFixture.word("generated", "simp", ["sɪmp"]),
            ],
            given
        )
        #expect(
            Set(CategoryFixture.lines(result)) == [
                "Läderach: brand, Swiss chocolate manufacturer", "Humira: medicine", "simp: word",
            ])
        #expect(result.questions.contains { $0.key == "simp" })
    }

    @Test
    internal func `REQ-CAT-7 a fictional name the dictionary has gains its series, last`() throws {
        var given = CategoryFixture.Given()
        given.evidence.fictionalNames = CategoryFixture.fictionalNames([
            ("Jordan", "Pokémon"), ("Zelda", "Pokémon"), ("Catwoman", "DC Comics"),
        ])
        let result = try CategoryFixture.merge(
            [
                try MergeFixture.name("wiktionary", "Jordan", ["ˈdʒɔɹdən"]),
                try MergeFixture.word("cmudict", "lead", ["lid"]),
                try MergeFixture.word("cmudict", "catwoman", ["ˈkæˌtwʊmən"]),
            ],
            given
        )
        // D-423: the meaning has the list's capitals, though the word has none.
        #expect(
            CategoryFixture.lines(result).filter { !$0.hasPrefix("lead") } == [
                "catwoman: word", "Jordan: name, surname and given name",
                "Catwoman: fiction, DC Comics", "Jordan: fiction, Pokémon",
            ])
    }

    @Test
    internal func `REQ-CAT-3 what is asked, with what the dictionary says already`() throws {
        var given = CategoryFixture.Given()
        given.evidence.ordinaryWords = [ExactText("gazebo")]
        given.evidence.fictionAnswers = [ExactText("bilbo baggins")]
        let town = try MergeFixture.specific(
            "wikipedia", "Boston", .place, ["ˈbɔstən"], context: "Boston, Lincolnshire")
        let result = try CategoryFixture.merge(
            [
                try MergeFixture.word("cmudict", "gazebo", ["ɡəˈziboʊ"]),
                try MergeFixture.word("cmudict", "grabman", ["ˈɡɹæbmən"]),
                // A possessive names nothing of its own.
                try MergeFixture.word("cmudict", "grabman's", ["ˈɡɹɑbmənz"]),
                try MergeFixture.word("wiktionary", "Boston", ["ˈbɔstən"]), town,
                try MergeFixture.word("wiktionary", "simp", ["sɪmp"]),
                try MergeFixture.name("generated", "Bilbo Baggins", ["ˈbɪlboʊ ˈbæɡɪnz"]),
                try MergeFixture.name("generated", "Woldu", ["ˈwoʊldu"]),
            ],
            given
        )
        // With fewer than P-CAT-1 keys, every key counts as popular, so all are asked; the
        // order is by popularity, then key.
        #expect(result.questions.allSatisfy { $0.list == .spellings })
        let boston = try #require(result.questions.first { $0.key == "boston" })
        #expect(boston.known == ["place: Boston, Lincolnshire"])
        #expect(boston.sounds == ["ˈbɔstən"])
        #expect(result.questions.first { $0.key == "gazebo" }?.known == ["word"])
        #expect(result.questions.contains { $0.key == "grabman" })
        #expect(!result.questions.contains { $0.key == "grabman's" })
    }

    @Test
    internal func `REQ-CAT-6 the names of series are made one`() throws {
        let result = try CategoryFixture.merge(
            [try MergeFixture.word("wiktionary", "Mithrandir", ["mɪˈθɹændɪɹ"])],
            "Mithrandir",
            [CategoryFixture.fiction("mɪˈθɹændɪɹ", series: "Tolkien's legendarium")]
        )
        #expect(CategoryFixture.lines(result) == ["Mithrandir: fiction, Middle-earth"])
    }

    @Test
    internal func `REQ-CAT-8 an answer without a source's own kind is counted`() throws {
        let place = try MergeFixture.specific(
            "wikipedia", "Boston", .place, ["ˈbɔstən"], context: "Boston")
        for (kind, differing) in [(EntryKind.name, 1), (.place, 0)] {
            let result = try CategoryFixture.merge(
                [place, try MergeFixture.word("wiktionary", "Boston", ["ˈbɔstən"])],
                "Boston",
                [CategoryFixture.meaning(kind, "ˈbɔstən")]
            )
            #expect(result.categoryCounts.differing == differing, "\(kind)")
        }
    }
}
