import Testing

@testable import PronounceKit

/// Tests of step 3's choice of a base, shared by the lookup and `gaps` (REQ-WF-1, D-244, D-353,
/// D-354), and of the entries only the AI answers give (D-351).
internal struct WordFormsBasesTests {
    /// An entry of one American pronunciation.
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - kind: The kind.
    ///   - ipa: The pronunciation.
    ///   - sources: Its sources.
    /// - Returns: The entry.
    /// - Throws: `EntryError` for a broken rule.
    private static func entry(
        _ spelling: String, _ kind: EntryKind, _ ipa: String, _ sources: [SourceCode]
    ) throws -> Entry {
        try Entry(
            spelling: spelling,
            kind: kind,
            pronunciations: [
                Pronunciation(
                    ipa: ipa,
                    language: .americanEnglish,
                    label: .common,
                    sources: sources,
                    confidence: 0.9
                )
            ])
    }

    /// The bases of a query, each with the entries the dictionary has for its text.
    ///
    /// - Parameters:
    ///   - query: The query.
    ///   - entries: The entries for each base's text.
    /// - Returns: The bases in REQ-WF-1's order.
    private static func bases(of query: String, _ entries: [String: [Entry]])
        -> [(base: InflectionBase, entries: [Entry])]
    {
        InflectionBase.candidates(of: query).map { ($0, entries[$0.text] ?? []) }
    }

    @Test
    internal func `D-351 an entry with only AI answers and an original counts as AI-only`()
        throws
    {
        let generated = try Self.entry("Woldu", .name, "ˈwoʊldu", [.generated])
        #expect(generated.isGeneratedOnly)
        let original = try Pronunciation(
            ipa: "wɔldu",
            language: #require(LanguageTag("am")),
            label: .original,
            sources: [SourceCode(rawValue: "wiktionary")],
            confidence: 0.9
        )
        let withOriginal = try Entry(
            spelling: "Woldu",
            kind: .name,
            pronunciations: generated.pronunciations + [original]
        )
        #expect(withOriginal.isGeneratedOnly)
        let shared = try Self.entry(
            "Woldu", .name, "ˈwoʊldu", [SourceCode(rawValue: "cmudict"), .generated])
        #expect(!shared.isGeneratedOnly)
    }

    @Test
    internal func `REQ-WF-1 every word base comes before any name base`() async throws {
        let cmudict = SourceCode(rawValue: "cmudict")
        // *Wades* has the name *Wade* without "s" and the word *wad* without "es".
        let entries = [
            "Wade": [try Self.entry("Wade", .name, "weɪd", [cmudict])],
            "Wad": [try Self.entry("wad", .word, "wɑd", [cmudict])],
        ]
        let derived = await WordForms.inflection(
            of: "Wades", bases: Self.bases(of: "Wades", entries)
        ) { false }
        #expect(derived?.detail == "from wad")
    }

    @Test
    internal func `D-353 an AI-only base is passed over only when asked`() async throws {
        let cmudict = SourceCode(rawValue: "cmudict")
        let indya = try Self.entry("Indya", .name, "ˈɪndjə", [.generated])
        let entries = ["indya": [indya]]
        var asked = 0
        let built = await WordForms.inflection(
            of: "indyas", bases: Self.bases(of: "indyas", entries)
        ) {
            asked += 1
            return false
        }
        #expect(built?.detail == "from Indya")
        #expect(asked == 1)
        let passed = await WordForms.inflection(
            of: "indyas", bases: Self.bases(of: "indyas", entries)
        ) { true }
        #expect(passed == nil)
        // A sourced entry of the same base is used instead, and nobody is asked for it.
        let sourced = try Self.entry("indya", .name, "ˈɪndiə", [cmudict])
        asked = 0
        let other = await WordForms.inflection(
            of: "indyas", bases: Self.bases(of: "indyas", ["indya": [sourced, indya]])
        ) {
            asked += 1
            return true
        }
        #expect(other?.pronunciations.first?.ipa == "ˈɪndiəz")
        #expect(asked == 0)
    }

    @Test
    internal func `D-398 a plain entry of any kind is a base, before a name`() async throws {
        let brand = try Self.entry("Netflix", .brand, "ˈnɛtˌflɪks", [.generated])
        let name = try Self.entry("Netflix", .name, "ˈnɛtflɪks", [.generated])
        let derived = await WordForms.inflection(
            of: "Netflix's", bases: Self.bases(of: "Netflix's", ["Netflix": [name, brand]])
        ) { false }
        #expect(derived?.kind == .brand)
        #expect(derived?.pronunciations.map(\.ipa) == ["ˈnɛtˌflɪksɪz"])
    }

    @Test
    internal func `D-407 a name and a character are bases in the order given`() async throws {
        let name = try Self.entry("Karolina", .name, "ˌkɛɹəˈlaɪnə", [.generated])
        let character = try Entry(
            spelling: "Karolina",
            kind: .fiction,
            pronunciations: Self.entry("Karolina", .word, "ˌkɛɹəˈlinə", [.generated])
                .pronunciations,
            context: "Marvel Comics"
        )
        for (entries, sound) in [
            ([name, character], "ˌkɛɹəˈlaɪnəz"), ([character, name], "ˌkɛɹəˈlinəz"),
        ] {
            let derived = await WordForms.inflection(
                of: "Karolina's", bases: Self.bases(of: "Karolina's", ["Karolina": entries])
            ) { false }
            #expect(derived?.pronunciations.map(\.ipa) == [sound])
        }
    }

    @Test
    internal func `REQ-WF-4 a compound's part is a word in small letters`() throws {
        let abbreviation = try Self.entry("HUD", .word, "hʌd", [.generated])
        let brand = try Self.entry("hud", .brand, "hʌd", [.generated])
        let word = try Self.entry("hud", .word, "hʌd", [.generated])
        #expect(WordForms.compoundPart(in: [abbreviation, brand, word], typed: "hud") == word)
        #expect(WordForms.compoundPart(in: [abbreviation, brand], typed: "hud") == nil)
        // D-277: typed as it is spelled, an abbreviation is meant.
        #expect(WordForms.compoundPart(in: [abbreviation, word], typed: "HUD") == abbreviation)
    }

    @Test(arguments: [("Wades", "from Wade"), ("Wade's", "from Wade"), ("wades", "from Wade")])
    internal func `REQ-WF-1 D-513 a name takes the endings of a noun`(
        query: String, detail: String
    ) async throws {
        let name = try Self.entry("Wade", .name, "weɪd", [SourceCode(rawValue: "cmudict")])
        let derived = await WordForms.inflection(
            of: query, bases: Self.bases(of: query, ["Wade": [name], "wade": [name]])
        ) { false }
        #expect(derived?.detail == detail)
        #expect(derived?.kind == .name)
    }

    @Test(arguments: ["Waded", "Wading", "wading"])
    internal func `REQ-WF-1 D-513 a name takes no past tense and no -ing`(
        query: String
    ) async throws {
        let cmudict = SourceCode(rawValue: "cmudict")
        let name = try Self.entry("Wade", .name, "weɪd", [cmudict])
        let entries = ["Wade": [name], "wade": [name]]
        let none = await WordForms.inflection(
            of: query, bases: Self.bases(of: query, entries)
        ) { false }
        #expect(none == nil)
        // Any other kind takes them.
        for kind in [EntryKind.word, .brand, .fiction, .person] {
            let other = try Self.entry("Wade", kind, "weɪd", [cmudict])
            let derived = await WordForms.inflection(
                of: query, bases: Self.bases(of: query, ["Wade": [other], "wade": [other]])
            ) { false }
            #expect(derived?.detail == "from Wade", "\(kind)")
        }
    }

    @Test
    internal func `REQ-WF-1 D-513 a word beside a name is the base of a past tense`() async throws {
        let cmudict = SourceCode(rawValue: "cmudict")
        let name = try Self.entry("Wade", .name, "weɪd", [cmudict])
        let word = try Self.entry("wade", .word, "weɪd", [cmudict])
        let derived = await WordForms.inflection(
            of: "Waded", bases: Self.bases(of: "Waded", ["Wade": [name, word]])
        ) { false }
        #expect(derived?.kind == .word)
        #expect(derived?.pronunciations.map(\.ipa) == ["ˈweɪdɪd"])
    }

    @Test
    internal func `REQ-WF-1 D-513 a name only the AI gave is not asked about for a past tense`()
        async throws
    {
        let indya = try Self.entry("Indya", .name, "ˈɪndjə", [.generated])
        let entries = ["indya": [indya]]
        var asked = 0
        let past = await WordForms.inflection(
            of: "indyaed", bases: Self.bases(of: "indyaed", entries)
        ) {
            asked += 1
            return true
        }
        #expect(past == nil)
        let found = WordForms.inflection(
            of: "indyaed", bases: Self.bases(of: "indyaed", entries), skippingGeneratedOnly: false)
        #expect(found.entry == nil)
        #expect(!found.metGeneratedOnly)
        // The plural of the same name is built, and asks.
        let plural = await WordForms.inflection(
            of: "indyas", bases: Self.bases(of: "indyas", entries)
        ) {
            asked += 1
            return false
        }
        #expect(plural?.detail == "from Indya")
        #expect(asked == 1)
    }

    @Test
    internal func `D-398 a specific entry is no base, and a fictional one keeps its series`()
        async throws
    {
        let pronunciations = try Self.entry("Pikachu", .word, "ˈpikətʃu", [.generated])
            .pronunciations
        let fiction = try Entry(
            spelling: "Pikachu", kind: .fiction, pronunciations: pronunciations, context: "Pokémon")
        let derived = await WordForms.inflection(
            of: "Pikachus", bases: Self.bases(of: "Pikachus", ["Pikachu": [fiction]])
        ) { false }
        #expect(derived?.context == "Pokémon")
        let place = try Entry(
            spelling: "Reading",
            kind: .place,
            pronunciations: pronunciations,
            context: "Reading, Pennsylvania"
        )
        let none = await WordForms.inflection(
            of: "Readings", bases: Self.bases(of: "Readings", ["Reading": [place]])
        ) { false }
        #expect(none == nil)
        #expect(WordForms.compoundPart(in: [place], typed: "Reading") == nil)
    }
}
