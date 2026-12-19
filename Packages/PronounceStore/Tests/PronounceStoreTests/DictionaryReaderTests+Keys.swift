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
}
