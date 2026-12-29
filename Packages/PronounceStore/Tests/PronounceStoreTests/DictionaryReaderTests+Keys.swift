import PronounceKit
import PronounceStore
import Testing

/// Tests of the reads of search keys, in pages and by prefix, and of entries by their sources
/// (REQ-READ-2, REQ-READ-6, D-319).
extension DictionaryReaderTests {
    @Test
    internal func `REQ-READ-2 the keys come in pages that cover every row once`() async throws {
        let reader = try Self.sample()
        let all = try await reader.searchKeys()
        var paged: [SearchKeyRow] = []
        var page = try await reader.searchKeys(after: nil, limit: 5)
        while !page.isEmpty {
            #expect(page.count <= 5)
            paged += page
            page = try await reader.searchKeys(after: page.last?.key, limit: 5)
        }
        #expect(paged == all)
        #expect(try await reader.searchKeys(after: all.last?.key, limit: 5).isEmpty)
    }

    @Test
    internal func `REQ-READ-2 the size of the listed keys is that of their bytes`() async throws {
        let reader = try Self.sample()
        let listed = try await reader.searchKeys(after: nil, limit: Int.max)
        let texts = listed.filter { $0.display != $0.key }.map(\.display.utf8.count)
        #expect(!texts.isEmpty)
        #expect(
            try await reader.keyListSize()
                == KeyListSize(
                    count: listed.count,
                    keyBytes: listed.map(\.key.utf8.count).reduce(0, +),
                    displayBytes: texts.reduce(0, +)))
    }

    @Test
    internal func `REQ-READ-6 keys by prefix, most popular, then shortest, then code points`()
        async throws
    {
        let all = try await Self.sample().searchKeys().map(\.key)
        let url = try Self.changed(
            "UPDATE search_key SET popularity = 7 WHERE key LIKE 'j%'; "
                + "UPDATE search_key SET popularity = 9 WHERE key = 'jordan'")
        let reader = try DictionaryReader(url: url)
        let jKeys = all.filter { $0.hasPrefix("j") }
        let expected =
            ["jordan"]
            // The sample's keys are ASCII, so code points sort as the strings do.
            + jKeys.filter { $0 != "jordan" }.sorted { ($0.count, $0) < ($1.count, $1) }
        let found = try await reader.searchKeys(startingWith: "j", limit: 10)
        #expect(found.map(\.key) == expected)
        #expect(found.first?.popularity == 9)
        #expect(try await reader.searchKeys(startingWith: "j", limit: 1).map(\.key) == ["jordan"])
        #expect(
            try await reader.searchKeys(startingWith: "jord", limit: 10).map(\.key) == ["jordan"])
        #expect(try await reader.searchKeys(startingWith: "", limit: 10).isEmpty)
        #expect(try await reader.searchKeys(startingWith: "zzzz", limit: 10).isEmpty)
    }

    @Test
    internal func `D-319 entries with a pronunciation from enough sources`() async throws {
        let reader = try Self.sample()
        let all = try await reader.entries(withPronunciationSources: 1)
        #expect(all.count > 1)
        #expect(all.map(\.spelling).contains("Jordan"))
        // Jordan's two references are of one source, which counts once.
        #expect(try await reader.entries(withPronunciationSources: 2).isEmpty)
    }

    @Test
    internal func `D-404 a key that is not listed is out of the pages and in the prefix reads`()
        async throws
    {
        let url = try Self.changed("UPDATE search_key SET listed = 0 WHERE key = 'jordan'")
        let reader = try DictionaryReader(url: url)
        let all = try await reader.searchKeys()
        #expect(all.filter { !$0.isListed }.map(\.key) == ["jordan"])
        let paged = try await reader.searchKeys(after: nil, limit: all.count)
        #expect(paged == all.filter(\.isListed))
        #expect(
            try await reader.searchKeys(startingWith: "jord", limit: 10).map(\.key) == ["jordan"])
        let unlisted = try await reader.unlistedSearchKeys(startingWith: "j", limit: 10)
        #expect(unlisted.map(\.key) == ["jordan"])
        #expect(try await reader.unlistedSearchKeys(startingWith: "p", limit: 10).isEmpty)
        #expect(try await reader.unlistedSearchKeys(startingWith: "", limit: 10).isEmpty)
    }

    @Test
    internal func `REQ-READ-7 a key's popularity is read whether or not it is listed`()
        async throws
    {
        let url = try Self.changed(
            "UPDATE search_key SET listed = 0, popularity = 41 WHERE key = 'jordan'")
        let reader = try DictionaryReader(url: url)
        #expect(try await reader.popularity(ofKey: "jordan") == 41)
        let listed = try #require(try await reader.searchKeys().first(where: \.isListed))
        #expect(try await reader.popularity(ofKey: listed.key) == listed.popularity)
        #expect(try await reader.popularity(ofKey: "jord") == nil)
    }

    @Test
    internal func `REQ-DB-6 a fictional name is not found by its series`() async throws {
        let entry = try Entry(
            spelling: "Pikachu",
            kind: .fiction,
            pronunciations: [
                Pronunciation(
                    ipa: "ˈpikətʃu",
                    language: .americanEnglish,
                    label: .common,
                    sources: [SampleDictionary.wikipedia],
                    confidence: 0.85
                )
            ],
            context: "Pokémon"
        )
        let whole = try Entry(
            spelling: "Ash Ketchum",
            kind: .fiction,
            pronunciations: entry.pronunciations,
            context: "Pokémon"
        )
        let contents = DictionaryContents(
            dataVersion: SampleDictionary.dataVersion,
            sources: SampleDictionary.sources,
            entries: [
                IndexedEntry(entry: entry, sort: 1, keys: ["pikachu"]),
                IndexedEntry(entry: whole, sort: 2, keys: ["ashketchum"]),
            ],
            searchKeys: [
                SearchKeyRow(key: "pikachu", popularity: 1, display: "Pikachu"),
                SearchKeyRow(key: "ashketchum", popularity: 1, display: "Ash Ketchum"),
            ]
        )
        let url = try SampleDictionary.newURL()
        try DictionaryWriter.write(contents, to: url)
        let reader = try DictionaryReader(url: url)
        #expect(try await reader.fullTextMatches(for: "pokemon").isEmpty)
        #expect(try await reader.fullTextMatches(for: "pikachu").isEmpty)
        #expect(try await reader.fullTextMatches(for: "ketchum").map(\.spelling) == ["Ash Ketchum"])
    }

    @Test
    internal func `D-406 a detail the AI wrote comes back marked`() async throws {
        let entry = { (kind: EntryKind, detail: String, isFromAI: Bool) throws in
            try Entry(
                spelling: "Germany",
                kind: kind,
                pronunciations: [
                    Pronunciation(
                        ipa: "ˈdʒɝməni",
                        language: .americanEnglish,
                        label: .common,
                        sources: [SampleDictionary.wikipedia],
                        confidence: 0.85
                    )
                ],
                detail: detail,
                isDetailFromAI: isFromAI
            )
        }
        let contents = DictionaryContents(
            dataVersion: SampleDictionary.dataVersion,
            sources: SampleDictionary.sources,
            entries: [
                IndexedEntry(
                    entry: try entry(.place, "Country in Europe", true),
                    sort: 1,
                    keys: ["germany"]
                ),
                IndexedEntry(entry: try entry(.name, "surname", false), sort: 2, keys: ["germany"]),
            ],
            searchKeys: [SearchKeyRow(key: "germany", popularity: 1, display: "Germany")]
        )
        let url = try SampleDictionary.newURL()
        try DictionaryWriter.write(contents, to: url)
        let read = try await DictionaryReader(url: url).entries(forKey: "germany")
        #expect(read.map(\.isDetailFromAI) == [true, false])
    }
}
