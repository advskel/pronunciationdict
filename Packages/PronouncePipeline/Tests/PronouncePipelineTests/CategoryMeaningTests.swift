import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of which entry each meaning of an answer takes, and of the order they come in
/// (REQ-CAT-1, REQ-CAT-4, REQ-IDX-3, D-420, D-423).
internal struct CategoryMeaningTests {
    @Test
    internal func `REQ-CAT-4 the second meaning of a word with two sounds is kept (SNP)`() throws {
        let result = try CategoryFixture.merge(
            [try MergeFixture.word("wiktionary", "SNP", ["snɪp", "ˌɛˌsɛnˈpi"])],
            "SNP",
            [
                CategoryFixture.meaning(.science, "snɪp"),
                CategoryFixture.meaning(
                    .organization, "ˌɛˌsɛnˈpi", detail: "Scottish National Party"),
            ]
        )
        #expect(
            CategoryFixture.lines(result) == [
                "SNP: science", "SNP: organization, Scottish National Party (AI)",
            ])
        #expect(
            result.entries.map { $0.entry.pronunciations.map(\.ipa) }
                == [["snɪp"], ["ˌɛs ˌɛn ˈpi"]])
    }

    @Test
    internal func `D-423 of two words that stand apart, a meaning takes the one with its sound`()
        throws
    {
        let words = [
            try MergeFixture.word("wiktionary", "LA", ["ˌɛˈleɪ"]),
            try MergeFixture.word("wiktionary", "la", ["lɑ"]),
        ]
        let result = try CategoryFixture.merge(
            words,
            "LA",
            [
                CategoryFixture.meaning(.place, "ˌɛˈleɪ", detail: "Los Angeles, California"),
                CategoryFixture.meaning(.word, "lɑ", spelling: "la"),
            ]
        )
        #expect(
            CategoryFixture.lines(result) == [
                "LA: place, Los Angeles, California (AI)", "la: word",
            ])
        // A word none of the meanings is about stays one.
        let one = try CategoryFixture.merge(
            words, "LA", [CategoryFixture.meaning(.place, "ˌɛˈleɪ")])
        #expect(CategoryFixture.lines(one) == ["LA: place", "la: word"])
    }

    @Test
    internal func `REQ-CAT-4 a name cut from a longer one becomes what the answer says`() throws {
        let krusty = try MergeFixture.name("generated", "Krusty the Clown", ["ˈkɹʌsti ðə ˈklaʊn"])
        let result = try CategoryFixture.merge(
            [krusty], "Krusty", [CategoryFixture.fiction("ˈkɹʌsti", series: "The Simpsons")])
        #expect(
            CategoryFixture.lines(result).filter { $0.hasPrefix("Krusty:") }
                == ["Krusty: fiction, The Simpsons, part of Krusty the Clown"])
        // A name by the answer too stays one, beside the other meaning.
        let both = try CategoryFixture.merge(
            [krusty],
            "Krusty",
            [
                CategoryFixture.meaning(.name, "ˈkɹʌsti"),
                CategoryFixture.fiction("ˈkɹʌsti", series: "The Simpsons"),
            ])
        #expect(
            CategoryFixture.lines(both).filter { $0.hasPrefix("Krusty:") }
                == ["Krusty: name, part of Krusty the Clown", "Krusty: fiction, The Simpsons"])
    }

    @Test
    internal func `REQ-CAT-1 nothing changes the kind the override list gives`() throws {
        let result = try CategoryFixture.merge(
            [try MergeFixture.word("override", "gnocchi", ["ˈnjoʊki"])],
            "Gnocchi",
            [CategoryFixture.meaning(.brand, "ˈnjoʊki", detail: "Pasta brand")]
        )
        #expect(CategoryFixture.lines(result).contains("gnocchi: word"))
    }

    @Test
    internal func `D-420 the main meaning's sound comes first, then the place itself`() throws {
        let place = { (context: String, ipa: String) in
            try MergeFixture.specific("wikipedia", "Berkeley", .place, [ipa], context: context)
        }
        let result = try CategoryFixture.merge(
            [
                place("Berkeley Castle", "ˈbɑɹkli"), place("Berkeley Heights", "ˈbɝkli"),
                place("Berkeley, California", "ˈbɝkli"),
                place("Berkeley, Gloucestershire", "ˈbɑɹkli"),
            ],
            "Berkeley",
            [CategoryFixture.meaning(.place, "ˈbɝkli")]
        )
        #expect(
            result.entries.map(\.entry.context) == [
                "Berkeley, California", "Berkeley Heights", "Berkeley, Gloucestershire",
                "Berkeley Castle",
            ])
        // Weak vowels do not count: Montpelier, Vermont is said nearly as the answer has it.
        let capital = try CategoryFixture.merge(
            [
                try MergeFixture.specific(
                    "wikipedia",
                    "Montpelier",
                    .place,
                    ["mɑntˈpiliɚ"],
                    context: "East Montpelier, Vermont"
                ),
                try MergeFixture.specific(
                    "wikipedia",
                    "Montpelier",
                    .place,
                    ["mɑntˈpiljɚ"],
                    context: "Montpelier, Vermont"
                ),
            ],
            "Montpelier",
            [CategoryFixture.meaning(.place, "mɑntˈpiliɚ")]
        )
        #expect(capital.entries.first?.entry.context == "Montpelier, Vermont")
        // Without an answer the place itself still comes before a thing named after it.
        let plain = try CategoryFixture.merge(
            [place("Berkeley Castle", "ˈbɑɹkli"), place("Berkeley, California", "ˈbɝkli")],
            CategoryFixture.Given())
        #expect(
            plain.entries.map(\.entry.context) == ["Berkeley, California", "Berkeley Castle"])
    }

    @Test
    internal func `REQ-CAT-6 a series the lists write otherwise has its one name`() throws {
        var given = CategoryFixture.Given()
        given.evidence.fictionalNames = CategoryFixture.fictionalNames([
            ("Gandalf", "Tolkien's legendarium")
        ])
        let result = try CategoryFixture.merge(
            [
                try MergeFixture.specific(
                    "generated",
                    "Mithrandir",
                    .fiction,
                    ["mɪˈθɹændɪɹ"],
                    context: "Tolkien's legendarium"
                ),
                try MergeFixture.name("cmudict", "Gandalf", ["ˈɡændɔlf"]),
            ],
            given
        )
        #expect(
            Set(CategoryFixture.lines(result)) == [
                "Mithrandir: fiction, Middle-earth", "Gandalf: name",
                "Gandalf: fiction, Middle-earth",
            ])
    }

    @Test
    internal func `D-425 a person's own entry says how the person is said (Swayze)`() throws {
        let patrick = try MergeFixture.specific(
            "wikipedia", "Swayze", .person, ["ˈsweɪzi"], context: "Patrick Swayze")
        let word = try MergeFixture.word("cmudict", "swayze", ["sweɪz"])
        let person = CategoryFixture.meaning(.person, "sweɪz")
        let name = CategoryFixture.meaning(.name, "sweɪz")
        // The word is the surname, and the person's sound is the person's own.
        for meanings in [[person, name], [person]] {
            let result = try CategoryFixture.merge([patrick, word], "Swayze", meanings)
            #expect(
                CategoryFixture.lines(result) == ["Swayze: person, Patrick Swayze", "Swayze: name"])
            #expect(result.entries.first?.entry.pronunciations.map(\.ipa) == ["ˈsweɪzi"])
        }
        // Without a person's entry of a source, and with one said so, the answer's person stands.
        #expect(
            CategoryFixture.lines(try CategoryFixture.merge([word], "Swayze", [person])) == [
                "Swayze: person"
            ])
    }

    @Test
    internal func `D-425 a sound several sources give, or a word's, is the person's too`() throws {
        let leonhard = try MergeFixture.specific(
            "sayhow", "Euler", .person, ["ˈjulɚ"], context: "Leonhard Euler")
        let euler = try ["cmudict", "moby", "wiktionary"].map { source in
            try MergeFixture.word(source, "euler", ["ˈɔɪlɚ"])
        }
        let person = CategoryFixture.meaning(.person, "ˈɔɪlɚ")
        let three = try CategoryFixture.merge(euler + [leonhard], "Euler", [person])
        #expect(three.entries.first?.entry.pronunciations.map(\.ipa) == ["ˈɔɪlɚ"])
        let two = try CategoryFixture.merge(Array(euler.dropLast()) + [leonhard], "Euler", [person])
        #expect(two.entries.first?.entry.pronunciations.map(\.ipa) == ["ˈjulɚ"])
        let called = try CategoryFixture.merge(
            Array(euler.dropLast()) + [leonhard],
            "Euler",
            [person, CategoryFixture.meaning(.word, "ˈɔɪlɚ")])
        #expect(called.entries.first?.entry.pronunciations.map(\.ipa) == ["ˈɔɪlɚ"])
    }

    @Test
    internal func `D-426 a word that joins a name does not change how it is first said (Barry)`()
        throws
    {
        let name = CategoryFixture.meaning(.name, "ˈbɑɹi")
        let sounds = { (records: [SourcedRecord]) in
            try CategoryFixture.merge(records, "Mary", [name]).entries.first?.entry.pronunciations
                .map(\.ipa)
        }
        let heraldry = [
            try MergeFixture.word("misaki_gold", "mary", ["ˈbɑɹi"]),
            try MergeFixture.word("moby", "mary", ["ˈbɑɹi"]),
        ]
        let own = [
            try MergeFixture.name("wiktionary", "Mary", ["ˈbɛɹi"]),
            try MergeFixture.name("moby", "Mary", ["ˈbɛɹi"]),
        ]
        #expect(try sounds(heraldry + own) == ["ˈbɛɹi", "ˈbɑɹi"])
        // One dictionary's name gives way to a sound that two give the word.
        #expect(try sounds(heraldry + [own[1]]) == ["ˈbɑɹi", "ˈbɛɹi"])
        #expect(try sounds([heraldry[0], own[1]]) == ["ˈbɛɹi", "ˈbɑɹi"])
    }

    @Test
    internal func `D-426 a numbered body in the sky comes after what it is named after (Elisa)`()
        throws
    {
        let result = try CategoryFixture.merge(
            [
                try MergeFixture.specific(
                    "wikipedia", "Mary", .science, ["ɪˈlaɪsə"], context: "956 Mary"),
                try MergeFixture.word("misaki_gold", "MARY", ["ɪˈlaɪzə"]),
                try MergeFixture.name("cmudict", "Mary", ["ɪˈlizə"]),
            ],
            "MARY",
            [
                CategoryFixture.meaning(.science, "ɪˈlaɪzə"),
                CategoryFixture.meaning(.name, "ɪˈlizə", spelling: "Mary"),
            ]
        )
        #expect(
            CategoryFixture.lines(result) == [
                "MARY: science", "Mary: name, given name", "Mary: science, 956 Mary",
            ])
    }
}
