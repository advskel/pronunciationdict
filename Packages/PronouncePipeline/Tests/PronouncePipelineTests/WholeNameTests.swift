import PronounceKit
import PronounceStore
import Testing

@testable import PronouncePipeline

/// Tests of the whole names of well-known people beside what the sources say of them (REQ-MRG-16,
/// D-534).
internal struct WholeNameTests {
    /// Merges the AI's whole names with the sources' records.
    ///
    /// - Parameters:
    ///   - names: The whole names, each with its sounds.
    ///   - records: The sources' records.
    ///   - titles: The article's title, by name.
    /// - Returns: The merge's result.
    /// - Throws: An error for a record that breaks a rule.
    private static func merged(
        _ names: [String: [String]], _ records: [SourcedRecord], titles: [String: String]
    ) throws -> MergeResult {
        var merger = Merger(names: MergeFixture.names, wordRanks: [:])
        merger.evidence.knownPeople = Set(
            names.keys.map { ExactText(SpellingKeys.mergeKey($0)) })
        merger.articlesOfPeople = Dictionary(
            uniqueKeysWithValues: titles.map { (ExactText($0.key), $0.value) })
        let answers = try names.sorted { $0.key < $1.key }.map { name, sounds in
            try MergeFixture.specific("generated", name, .person, sounds, context: name)
        }
        return try merger.merge(records + answers)
    }

    /// The spellings that a search key finds.
    ///
    /// - Parameters:
    ///   - key: The key.
    ///   - result: The merge's result.
    /// - Returns: The spellings, in `sort` order.
    private static func found(_ key: String, in result: MergeResult) -> [String] {
        result.entries.filter { $0.keys.contains(key) }.map(\.entry.spelling)
    }

    @Test
    internal func `REQ-MRG-16 a whole name has the source's surname, and is found alone`() throws {
        let result = try Self.merged(
            ["Albert Einstein": ["ˌælbɚt ˈaɪnʃtaɪn", "ˌælbɚt ˈaɪnstɪn"]],
            [
                MergeFixture.specific(
                    "wikipedia",
                    "Einstein",
                    .person,
                    ["ˈaɪnstaɪn"],
                    context: "Albert Einstein"
                )
            ],
            titles: [:]
        )
        let whole = try #require(MergeFixture.entry(result, "Albert Einstein", .person))
        // Both of the AI's sounds become one.
        #expect(whole.pronunciations.map(\.ipa) == ["ˌælbɚt ˈaɪnstaɪn"])
        #expect(whole.pronunciations.allSatisfy { $0.label == .aiAnswer })
        #expect(Self.found("alberteinstein", in: result) == ["Albert Einstein"])
        #expect(Self.found("einstein", in: result) == ["Einstein"])
    }

    @Test
    internal func `REQ-MRG-16 a whole name that the override list corrects is found alone too`()
        throws
    {
        let result = try Self.merged(
            ["Leo Tolstoy": ["ˌlɛv tɔlˈstɔɪ"]],
            [
                MergeFixture.specific(
                    "wikipedia", "Tolstoy", .person, ["ˈtoʊlstɔɪ"], context: "Leo Tolstoy"),
                MergeFixture.specific(
                    "override",
                    "Leo Tolstoy",
                    .person,
                    ["ˌlioʊ ˈtɑlstɔɪ"],
                    context: "Leo Tolstoy"
                ),
            ],
            titles: [:]
        )
        let whole = try #require(MergeFixture.entry(result, "Leo Tolstoy", .person))
        // The list's sound stays as it is, and the AI's takes the source's surname.
        #expect(whole.pronunciations.map(\.ipa) == ["ˌlioʊ ˈtɑlstɔɪ", "ˌlɛv ˈtoʊlstɔɪ"])
        #expect(Self.found("leotolstoy", in: result) == ["Leo Tolstoy"])
        #expect(Self.found("tolstoy", in: result) == ["Tolstoy"])
    }

    @Test
    internal func `REQ-MRG-16 another name of the person stays beside the one known`() throws {
        let result = try Self.merged(
            ["Lil Uzi Vert": ["ˌlɪl ˌuzi ˈvɝt"]],
            [
                MergeFixture.specific(
                    "wikipedia",
                    "Symere Bysil",
                    .person,
                    ["saɪˈmɪɹ ˈbaɪsəl"],
                    context: "Lil Uzi Vert"
                )
            ],
            titles: [:]
        )
        #expect(
            Set(Self.found("liluzivert", in: result)) == ["Lil Uzi Vert", "Symere Bysil"])
        let whole = try #require(MergeFixture.entry(result, "Lil Uzi Vert", .person))
        #expect(whole.pronunciations.map(\.ipa) == ["ˌlɪl ˌuzi ˈvɝt"])
    }

    @Test(arguments: [
        // A first name, whose main stress is not the name's; a word of one syllable at the end
        // and before it; two words; and what does not fit the whole name.
        ("Adolf", "ˈeɪdɔlf", "Adolf Moe", "ˌædɑlf ˈmoʊ", "ˌeɪdɔlf ˈmoʊ"),
        ("Moe", "mu", "Adolf Moe", "ˌædɑlf ˈmoʊ", "ˌædɑlf ˈmu"),
        ("Dee", "di", "Dee Moore", "ˈdeɪ ˈmʊɹ", "ˌdi ˈmʊɹ"),
        ("Van Vliet", "væn ˈvlit", "Don Van Vliet", "ˌdɑn ˌvɑn ˈvlaɪt", "ˌdɑn ˌvæn ˈvlit"),
        ("Moe", "ˈmoʊ ˈmoʊ", "Adolf Moe", "ˌædɑlf ˈmu", "ˌædɑlf ˈmu"),
        ("Roe", "ɹoʊ", "Adolf Moe", "ˌædɑlf ˈmu", "ˌædɑlf ˈmu"),
    ])
    internal func `REQ-MRG-16 the source's part takes the stress of its place`(
        part: String, said: String, name: String, whole: String, fitted: String
    ) throws {
        let result = try Self.merged(
            [name: [whole]],
            [MergeFixture.specific("wikipedia", part, .person, [said], context: name)],
            titles: [:])
        let entry = try #require(MergeFixture.entry(result, name, .person))
        #expect(entry.pronunciations.map(\.ipa) == [fitted])
    }

    @Test
    internal func `REQ-MRG-16 the article's title finds the person under Wikidata's spelling`()
        throws
    {
        let result = try Self.merged(
            ["Fyodor Dostoyevsky": ["ˌfjoʊdɚ ˌdɔstəˈjɛvski"]],
            [
                MergeFixture.specific(
                    "wikipedia",
                    "Dostoevsky",
                    .person,
                    ["ˌdɑstəˈjɛfski"],
                    context: "Fyodor Dostoevsky"
                )
            ],
            titles: ["Fyodor Dostoyevsky": "Fyodor Dostoevsky"]
        )
        for key in ["fyodordostoevsky", "fyodordostoyevsky"] {
            #expect(Self.found(key, in: result) == ["Fyodor Dostoyevsky"])
        }
        #expect(Self.found("dostoevsky", in: result) == ["Dostoevsky"])
        // A suggestion shows each as it is typed, and both are compared with slips.
        for (key, text) in [
            ("fyodordostoevsky", "Fyodor Dostoevsky"), ("fyodordostoyevsky", "Fyodor Dostoyevsky"),
        ] {
            let row = try #require(result.searchKeys.first { $0.key == key })
            #expect(row.display == text)
            #expect(row.isListed)
        }
    }

    @Test
    internal func `REQ-MRG-16 a namesake's article says nothing of the best known`() throws {
        let sources = [("Jim Jordan (actor)", "ˈdʒɝdən"), ("Paul Graham (programmer)", "ɡɹæm")]
        let result = try Self.merged(
            ["Jim Jordan": ["ˌdʒɪm ˈdʒɔɹdən"], "Paul Graham": ["ˌpɔl ˈɡɹeɪəm"]],
            sources.map { title, sound in
                let surname = title.split(separator: " ")[1]
                return try MergeFixture.specific(
                    "wikipedia", String(surname), .person, [sound], context: title)
            },
            titles: ["Jim Jordan": "Jim Jordan", "Paul Graham": "Paul Graham (programmer)"]
        )
        let jordan = try #require(MergeFixture.entry(result, "Jim Jordan", .person))
        #expect(jordan.pronunciations.map(\.ipa) == ["ˌdʒɪm ˈdʒɔɹdən"])
        let graham = try #require(MergeFixture.entry(result, "Paul Graham", .person))
        #expect(graham.pronunciations.map(\.ipa) == ["ˌpɔl ˈɡɹæm"])
    }

    @Test
    internal func `D-537 the name that was asked still finds the person`() throws {
        var merger = Merger(names: MergeFixture.names, wordRanks: [:])
        merger.evidence.knownPeople = [ExactText("billie eilish")]
        merger.spellingsOfPeople = ArticleSpelling(
            of: ["Billie Eillish"],
            titles: [ExactText("Billie Eillish"): "Billie Eilish"],
            people: [],
            except: .empty
        )
        let result = try merger.merge([
            MergeFixture.specific(
                "generated", "Billie Eilish", .person, ["ˌbɪli ˈaɪlɪʃ"], context: "Billie Eilish")
        ])
        for key in ["billieeilish", "billieeillish"] {
            #expect(Self.found(key, in: result) == ["Billie Eilish"])
            #expect(result.searchKeys.first { $0.key == key }?.display == "Billie Eilish")
        }
    }
}
