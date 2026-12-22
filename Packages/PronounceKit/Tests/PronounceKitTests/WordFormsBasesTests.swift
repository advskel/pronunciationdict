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
        let adres = try Self.entry("Adres", .name, "ˈɑdɹɛs", [.generated])
        let entries = ["adres": [adres]]
        var asked = 0
        let built = await WordForms.inflection(
            of: "adress", bases: Self.bases(of: "adress", entries)
        ) {
            asked += 1
            return false
        }
        #expect(built?.detail == "from Adres")
        #expect(asked == 1)
        let passed = await WordForms.inflection(
            of: "adress", bases: Self.bases(of: "adress", entries)
        ) { true }
        #expect(passed == nil)
        // A sourced entry of the same base is used instead, and nobody is asked for it.
        let sourced = try Self.entry("adres", .name, "ˈædɹɛs", [cmudict])
        asked = 0
        let other = await WordForms.inflection(
            of: "adress", bases: Self.bases(of: "adress", ["adres": [sourced, adres]])
        ) {
            asked += 1
            return true
        }
        #expect(other?.pronunciations.first?.ipa == "ˈædɹɛsɪz")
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
