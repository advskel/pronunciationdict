import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of how an article joins the words and names of its spelling (REQ-CAT-5, D-415, D-421).
internal struct CategoryArticleTests {
    /// An article the AI pass calls a word or a name.
    private struct Article {
        /// Its spelling.
        let spelling: String

        /// Its pronunciation.
        let ipa: String

        /// Its title.
        let title: String

        /// Its short description.
        let detail: String

        /// What the AI pass calls it.
        var kind = EntryKind.word
    }

    /// The lines of a merge of words and articles.
    ///
    /// - Parameters:
    ///   - words: The words' records.
    ///   - articles: The articles.
    ///   - answers: The answers for spellings.
    /// - Returns: The result.
    /// - Throws: An error when a record breaks a rule or the merge fails.
    private static func merge(
        _ words: [SourcedRecord], _ articles: [Article], answers: [SpellingCategories]
    ) throws -> MergeResult {
        let records = try articles.map { article in
            MergeFixture.make(
                "wikipedia",
                try Record(
                    spelling: article.spelling,
                    kind: .topic,
                    pronunciations: [RecordPronunciation(ipa: article.ipa)],
                    context: article.title,
                    detail: article.detail,
                    isFromOverrideList: false
                ))
        }
        let topics = articles.map { article in
            CategoryFixture.topic(article.spelling, article.title, article.kind)
        }
        return try CategoryFixture.merge(
            words + records, CategoryFixture.Given(spellings: answers, topics: topics))
    }

    /// An answer for a spelling.
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - meanings: Its meanings.
    /// - Returns: The answer.
    private static func answer(_ spelling: String, _ meanings: [CategoryMeaning])
        -> SpellingCategories
    {
        SpellingCategories(
            key: SpellingKeys.mergeKey(spelling), spelling: spelling, meanings: meanings)
    }

    @Test
    internal func `D-415 an article of another title and another sound keeps its title (real)`()
        throws
    {
        let real = Article(
            spelling: "real", ipa: "ɹeɪˈɑl", title: "Spanish real", detail: "Currency of Spain")
        let result = try Self.merge(
            [try MergeFixture.word("cmudict", "real", ["ˈɹiəl"])], [real], answers: [])
        #expect(
            CategoryFixture.lines(result) == [
                "real: word", "real: word, Spanish real, Currency of Spain",
            ])
        #expect(result.entries.first?.entry.pronunciations.map(\.ipa) == ["ˈɹiəl"])
    }

    @Test
    internal func `D-415 an article titled with a word comes after the word's own (leading)`()
        throws
    {
        let article = Article(
            spelling: "leading", ipa: "ˈlɛdɪŋ", title: "Leading", detail: "Spacing between lines")
        let result = try Self.merge(
            [
                try MergeFixture.word("cmudict", "leading", ["ˈlidɪŋ"]),
                try MergeFixture.word("wiktionary", "leading", ["ˈlidɪŋ"]),
                try MergeFixture.word("moby", "leading", ["ˈlɛdɪŋ"]),
            ],
            [article],
            answers: [])
        // Wikipedia outranks them both, and says nothing here of what the word mostly means.
        #expect(CategoryFixture.lines(result) == ["leading: word"])
        #expect(
            result.entries.first?.entry.pronunciations.map(\.ipa) == ["ˈlidɪŋ", "ˈlɛdɪŋ"])
    }

    @Test
    internal func `D-415 an article counts against a single dictionary's word (ciabatta)`() throws {
        let bread = Article(
            spelling: "ciabatta", ipa: "tʃəˈbɑtə", title: "Ciabatta", detail: "Italian bread")
        let word = try MergeFixture.word("misaki_gold", "ciabatta", ["sɪˈbɑtə"])
        let sounds = { (words: [SourcedRecord]) in
            try Self.merge(words, [bread], answers: []).entries.first?.entry.pronunciations
                .map(\.ipa)
        }
        #expect(try sounds([word]) == ["tʃəˈbɑtə", "sɪˈbɑtə"])
        // Two dictionaries that agree say what the word mostly is.
        #expect(
            try sounds([word, try MergeFixture.word("cmudict", "ciabatta", ["sɪˈbɑtə"])])
                == ["sɪˈbɑtə", "tʃəˈbɑtə"])
    }

    @Test
    internal func `D-415 an article said nearly as its word gives its description (pundit)`()
        throws
    {
        let article = Article(
            spelling: "pundit", ipa: "ˈpʌndɪt", title: "Pundit", detail: "Person with opinions")
        let sense = Article(
            spelling: "clique", ipa: "klik", title: "Clique (graph theory)", detail: "Subset")
        let result = try Self.merge(
            [
                try MergeFixture.word("cmudict", "pundit", ["ˈpʌndət"]),
                try MergeFixture.word("cmudict", "clique", ["klik"]),
            ],
            [article, sense],
            answers: [])
        // An article on one sense joins too, without a description.
        #expect(
            CategoryFixture.lines(result) == ["clique: word", "pundit: word, Person with opinions"])
        let clique = try #require(MergeFixture.entry(result, "clique", .word))
        #expect(clique.pronunciations.first?.sources.map(\.rawValue) == ["wikipedia", "cmudict"])
        // With no word to join, an article on a sense of it is the word.
        let alone = try Self.merge([], [sense], answers: [])
        #expect(CategoryFixture.lines(alone) == ["clique: word, Subset"])
    }

    @Test
    internal func `D-415 an article on a name is one of the name's own sources (Margot)`() throws {
        let given = Article(
            spelling: "Mary", ipa: "ˈmɑɹi", title: "Mary", detail: "Given name", kind: .name)
        let own = try MergeFixture.name("moby", "Mary", ["ˈmɛɹi"])
        // Wikipedia's rank puts its sound first, as D-417 has it for any name of one dictionary.
        for article in [
            given,
            Article(
                spelling: "Mary", ipa: "ˈmɑɹi", title: "Mary (name)", detail: "Name", kind: .name),
        ] {
            let result = try Self.merge([own], [article], answers: [])
            #expect(CategoryFixture.lines(result) == ["Mary: name, given name"])
            #expect(result.entries.first?.entry.pronunciations.map(\.ipa) == ["ˈmɑɹi", "ˈmɛɹi"])
        }
        // Two dictionaries that agree still come first.
        let agreed = try Self.merge(
            [own, try MergeFixture.name("cmudict", "Mary", ["ˈmɛɹi"])], [given], answers: [])
        #expect(agreed.entries.first?.entry.pronunciations.map(\.ipa) == ["ˈmɛɹi", "ˈmɑɹi"])
        // An article on a family of the name, said otherwise, is not on the name.
        let family = Article(
            spelling: "Mary", ipa: "ˈmɑɹi", title: "Mary family", detail: "Family", kind: .name)
        #expect(
            CategoryFixture.lines(try Self.merge([own], [family], answers: [])) == [
                "Mary: name, given name", "Mary: name, Mary family, Family",
            ])
    }

    @Test
    internal func `D-415 an article that stands apart comes after the other entries (Nice)`()
        throws
    {
        let biscuit = Article(
            spelling: "Nice", ipa: "nis", title: "Nice biscuit", detail: "Biscuit")
        let city = try MergeFixture.specific(
            "wikipedia", "Nice", .place, ["nis"], context: "Nice")
        let result = try Self.merge(
            [city, try MergeFixture.word("cmudict", "nice", ["naɪs"])],
            [biscuit],
            answers: [Self.answer("nice", [CategoryFixture.meaning(.word, "naɪs")])])
        #expect(
            CategoryFixture.lines(result) == [
                "nice: word", "Nice: place, Nice",
                "Nice: word, Nice biscuit, Biscuit",
            ])
    }

    @Test
    internal func `D-415 an article never becomes a spelling's main meaning (Cairo)`() throws {
        let ship = Article(
            spelling: "Cairo", ipa: "ˈkɛɹoʊ", title: "USS Cairo", detail: "Ironclad warship")
        let capital = try MergeFixture.specific(
            "wikipedia", "Cairo", .place, ["ˈkaɪɹoʊ"], context: "Cairo")
        let answer = Self.answer(
            "Cairo",
            [CategoryFixture.meaning(.place, "ˈkaɪɹoʊ"), CategoryFixture.meaning(.name, "ˈkaɪɹoʊ")])
        let result = try Self.merge(
            [capital, try MergeFixture.name("wiktionary", "Cairo", ["ˈkaɪɹoʊ"])],
            [ship],
            answers: [answer])
        #expect(
            CategoryFixture.lines(result) == [
                "Cairo: place", "Cairo: name", "Cairo: word, USS Cairo, Ironclad warship",
            ])
        #expect(result.entries.first?.entry.pronunciations.map(\.ipa) == ["ˈkaɪɹoʊ"])
    }

    @Test
    internal func `D-415 a meaning takes its own description or none (Uber)`() throws {
        let article = Article(
            spelling: "uber", ipa: "ˈubɚ", title: "Über", detail: "German word meaning above")
        let meanings = [
            CategoryFixture.meaning(.brand, "ˈubɚ", detail: "Ride-hailing company"),
            CategoryFixture.meaning(.word, "ˈubɚ"), CategoryFixture.meaning(.name, "ˈubɚ"),
        ]
        let result = try Self.merge(
            [try MergeFixture.word("cmudict", "uber", ["ˈubɚ"])],
            [article],
            answers: [Self.answer("Uber", meanings)])
        #expect(
            CategoryFixture.lines(result) == [
                "Uber: brand, Ride-hailing company (AI)", "uber: word, German word meaning above",
                "Uber: name",
            ])
        // A word that becomes another kind loses the description it had as a word.
        let brand = try Self.merge(
            [try MergeFixture.word("cmudict", "uber", ["ˈubɚ"])],
            [article],
            answers: [Self.answer("Uber", [CategoryFixture.meaning(.brand, "ˈubɚ")])])
        #expect(CategoryFixture.lines(brand) == ["Uber: brand"])
    }

    @Test
    internal func `D-421 an article on a common noun joins the word, and a drug takes it in`()
        throws
    {
        let article = { (spelling: String, kind: EntryKind, ipa: String, detail: String) in
            try MergeFixture.make(
                "wikipedia",
                Record(
                    spelling: spelling,
                    kind: kind,
                    pronunciations: [RecordPronunciation(ipa: ipa)],
                    context: spelling,
                    detail: detail,
                    isFromOverrideList: false
                ))
        }
        let result = try CategoryFixture.merge(
            [
                try MergeFixture.word("cmudict", "potato", ["pəˈteɪtoʊ"]),
                try article("Potato", .science, "pəˈteɪtoʊ", "Starchy tuber"),
                try MergeFixture.word("cmudict", "aspirin", ["ˈæspɹɪn"]),
                try article("Aspirin", .medicine, "ˈæspɪɹɪn", "Pain medication"),
                // The fish is no constellation, and *lead* is another word than Pb.
                try MergeFixture.word("cmudict", "dorado", ["dəˈɹɑdoʊ"]),
                try article("Dorado", .science, "dəˈɹɑdoʊ", "Constellation in the southern sky"),
                try MergeFixture.word("cmudict", "lead", ["lid"]),
                try article("Lead", .science, "lɛd", "Chemical element"),
            ],
            CategoryFixture.Given()
        )
        #expect(
            Set(CategoryFixture.lines(result)) == [
                "potato: word, Starchy tuber", "aspirin: medicine, Pain medication",
                "dorado: word", "Dorado: science, Dorado, Constellation in the southern sky",
                "lead: word", "Lead: science, Lead, Chemical element",
            ])
        let aspirin = try #require(MergeFixture.entry(result, "aspirin", .medicine))
        #expect(aspirin.pronunciations.first?.ipa == "ˈæspɹɪn")
    }
}
