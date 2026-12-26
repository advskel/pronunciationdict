import PronounceKit
import Testing

@testable import PronounceStore

/// Tests of the short rows of rare names, which schema version 5 added (REQ-DB-11, REQ-READ-6,
/// REQ-READ-8).
@Suite(.temporaryFolder)
internal struct RareNameTests {
    /// The sources, with the AI answers and Wiktionary.
    private static let sources =
        SampleDictionary.sources
        + ["generated", "wiktionary"].enumerated().map { place, code in
            DictionarySource(
                code: SourceCode(rawValue: code),
                name: code,
                rank: 20 + place,
                license: "CC-BY-SA-4.0",
                url: "https://example.org",
                version: "1",
                credit: code
            )
        }

    /// A name with American pronunciations that only the AI gives, then native forms.
    ///
    /// - Parameters:
    ///   - spelling: The name.
    ///   - sounds: The American pronunciations.
    ///   - native: The native forms.
    ///   - confidence: The American pronunciations' confidence.
    ///   - detail: The detail.
    /// - Returns: The entry.
    /// - Throws: `EntryError` for a broken rule.
    private static func name(
        _ spelling: String,
        _ sounds: [String],
        native: [Pronunciation] = [],
        confidence: Double = 0.9,
        detail: String? = nil
    ) throws -> Entry {
        let american = try sounds.map { ipa in
            try Pronunciation(
                ipa: ipa,
                language: .americanEnglish,
                label: .aiAnswer,
                sources: [.generated],
                confidence: confidence,
                reviewed: false
            )
        }
        return try Entry(
            spelling: spelling, kind: .name, pronunciations: american + native, detail: detail)
    }

    /// A native form.
    ///
    /// - Parameters:
    ///   - ipa: Its sound, or empty.
    ///   - code: Its language.
    ///   - written: Its spelling, if known.
    ///   - sources: Its sources.
    /// - Returns: The pronunciation.
    /// - Throws: `EntryError` for a broken rule, or an issue for an unknown language.
    private static func native(
        _ ipa: String, _ code: String, _ written: NativeSpelling?, from sources: [String]
    ) throws -> Pronunciation {
        try Pronunciation(
            ipa: ipa,
            language: try #require(LanguageTag(code)),
            label: .original,
            sources: sources.map(SourceCode.init(rawValue:)),
            confidence: 0.9,
            reviewed: sources != ["generated"],
            written: written
        )
    }

    /// Writes entries with a key each and opens the file.
    ///
    /// - Parameters:
    ///   - entries: The entries.
    ///   - popularity: Each key's popularity.
    ///   - listed: The spellings whose key the key list has.
    /// - Returns: The reader.
    /// - Throws: An error if writing or opening fails.
    private static func written(
        _ entries: [Entry], popularity: Int = 1, listed: Set<String> = []
    ) throws -> DictionaryReader {
        var rows: [String: SearchKeyRow] = [:]
        for entry in entries {
            let key = SpellingKeys.searchKey(entry.spelling)
            rows[key] = SearchKeyRow(
                key: key,
                popularity: popularity,
                display: entry.spelling,
                isListed: listed.contains(entry.spelling)
            )
        }
        let url = try SampleDictionary.newURL()
        try DictionaryWriter.write(
            DictionaryContents(
                dataVersion: SampleDictionary.dataVersion,
                sources: sources,
                entries: entries.enumerated().map { place, entry in
                    IndexedEntry(
                        entry: entry, sort: place, keys: [SpellingKeys.searchKey(entry.spelling)])
                },
                searchKeys: Array(rows.values)
            ),
            to: url)
        #expect(try DictionaryCheck.problems(in: url).isEmpty)
        return try DictionaryReader(url: url)
    }

    /// The keys in `rare_name`.
    ///
    /// - Parameter reader: The dictionary.
    /// - Returns: The keys, in order.
    /// - Throws: An error of SQLite.
    private static func rareKeys(_ reader: DictionaryReader) throws -> [String] {
        try reader.queue.read { try RareName.rows($0, "ORDER BY key", arguments: []).map(\.key) }
    }

    @Test
    internal func `REQ-DB-11 every field of a rare name comes back from its row`() async throws {
        let wei = NativeSpelling("韦", traditional: "韋")
        let chinese = try Self.native("weɪ̯˧˥", "zh", wei, from: ["wiktionary", "generated"])
        let arabic = try Self.native("", "ar", NativeSpelling("زينب"), from: ["generated"])
        let entries = try [
            Self.name("Balgyn", ["bɑlˈɡin"]),
            Self.name("McAbcee", ["mɪˈkæbsi", "məˈkæbsi"], confidence: 0.63, detail: "surname"),
            Self.name("Ðalý", ["ˈdɑli"], native: [Self.native("", "is", nil, from: ["generated"])]),
            Self.name("Weixq", ["weɪ"], native: [chinese]),
            Self.name("Zainix", ["ˈzeɪnɪb"], native: [arabic]),
        ]
        let reader = try Self.written(entries)
        #expect(try Self.rareKeys(reader).count == entries.count)
        for entry in entries {
            let key = SpellingKeys.searchKey(entry.spelling)
            // Typed with its accents or without, the key is the same (REQ-KEY-1).
            #expect(try await reader.entries(forKey: key) == [entry])
            #expect(try await reader.popularity(ofKey: key) == 1)
        }
        #expect(reader.facts.entryCount == entries.count)
        #expect(reader.facts.pronCount == entries.reduce(0) { $0 + $1.pronunciations.count })
        #expect(try await reader.searchKeys(after: nil, limit: 10).isEmpty)
        #expect(Set(try await reader.searchKeys().map(\.display)) == Set(entries.map(\.spelling)))
        #expect(try await reader.keys(ofKind: .name).count == entries.count)
    }

    @Test
    internal func `REQ-DB-11 an entry that a row cannot hold whole stays an entry`() async throws {
        let sourced = try Entry(
            spelling: "Sourced",
            kind: .name,
            pronunciations: [SampleDictionary.cmudictPron("sɔɹst", label: .common, note: nil)])
        let twice = try ["魏", "伟"].map { text in
            try Self.native("", "zh", NativeSpelling(text), from: ["generated"])
        }
        let entries = try [
            // In the key list, given by a source, and with two native spellings.
            Self.name("Listed", ["ˈlɪstɪd"]), sourced,
            Self.name("Twice", ["twaɪs"], native: twice),
            // Two entries of one key, and a name of two words, which full-text search finds.
            Self.name("Same", ["seɪm"]), Self.name("Sáme", ["sɑm"]),
            Self.name("De Rare", ["də ˈɹɛɹ"]),
        ]
        let reader = try Self.written(entries, listed: ["Listed"])
        #expect(try Self.rareKeys(reader).isEmpty)
        for entry in entries {
            let key = SpellingKeys.searchKey(entry.spelling)
            #expect(try await reader.entries(forKey: key).contains(entry))
        }
    }

    @Test
    internal func `REQ-READ-6 rare names come after the other keys and best first`() async throws {
        let rare = try ["Karinax", "Karin", "Karima"].map { try Self.name($0, ["kəˈɹin"]) }
        let reader = try Self.written(rare + [Self.name("Karl", ["kɑɹl"])], listed: ["Karl"])
        #expect(
            try await reader.rareKeys(startingWith: "kar", limit: 2).map(\.display) == [
                "Karin", "Karima",
            ])
        #expect(
            try await reader.searchKeys(startingWith: "kar", limit: 3).map(\.display) == [
                "Karl", "Karin", "Karima",
            ])
        #expect(try await reader.searchKeys(startingWith: "kar", limit: 1).map(\.key) == ["karl"])
        #expect(try await reader.rareKeys(startingWith: "", limit: 5).isEmpty)
        #expect(try await reader.unlistedSearchKeys(startingWith: "kar", limit: 5).isEmpty)
    }

    @Test
    internal func `REQ-READ-8 a rare name's beginning is known`() async throws {
        let reader = try Self.written(
            [Self.name("Karin", ["kəˈɹin"]), Self.name("Olaf", ["ˈoʊlɑf"])], listed: ["Olaf"])
        #expect(try await reader.hasUnlistedKey(startingWith: "kar"))
        #expect(try await !reader.hasUnlistedKey(startingWith: "ol"))
        #expect(try await !reader.hasUnlistedKey(startingWith: "karinb"))
        #expect(try await !reader.hasUnlistedKey(startingWith: ""))
    }
}
