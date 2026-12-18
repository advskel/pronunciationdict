import PronounceKit
import PronounceStore
import Testing

@testable import PronounceFlow

/// Tests of the suggestions for the text typed so far (`07` §2, REQ-SRCH-1, REQ-SRCH-2).
internal struct SuggestionSearchTests {
    /// The keys of the stand-in reader, in key order.
    private static let keys = [
        SearchKeyRow(key: "jahns", popularity: 200, display: "Jahns"),
        SearchKeyRow(key: "johns", popularity: 50, display: "johns"),
        SearchKeyRow(key: "johnsmith", popularity: 64, display: "John Smith"),
        SearchKeyRow(key: "johnson", popularity: 100, display: "johnson"),
    ]

    /// The key list of some rows, as loaded.
    ///
    /// - Parameter rows: The rows, in key order.
    /// - Returns: The loaded list.
    /// - Throws: `SearchKeyListError` for rows out of order.
    private static func loaded(_ rows: [SearchKeyRow]) throws -> LoadedKeyList {
        var list = SearchKeyList()
        for row in rows {
            try list.append(key: row.key, popularity: row.popularity, display: row.display)
        }
        return LoadedKeyList(list: list, loadTime: .zero)
    }

    /// The key list of the fixture dictionary.
    ///
    /// - Returns: The opened dictionary and its loaded list.
    /// - Throws: An error if the fixture cannot be read.
    private static func fixture() async throws -> (OpenedDictionary, LoadedKeyList) {
        let opened = try await FixtureDictionary.opened()
        let loader = KeyListLoader(clock: FlowClock(ManualClock()))
        await loader.start(reading: opened.reader)
        let list = try #require(await loader.finished())
        return (opened, list)
    }

    @Test
    internal func `D-237 true prefixes, then full-text matches, then typo matches, each once`()
        async throws
    {
        let smith = try TestEntries.entry(
            "Smith",
            .person,
            [TestEntries.american("smɪθ", ["wikipedia"])],
            context: "John Smith",
            detail: nil
        )
        let stewart = try TestEntries.entry(
            "Stewart",
            .person,
            [TestEntries.american("ˈstuɚt", ["wikipedia"])],
            context: "John Stewart",
            detail: nil
        )
        let reader = StubReader([:], error: nil, keys: Self.keys, fullText: [smith, stewart])
        let search = SuggestionSearch(reader: reader, keyList: try Self.loaded(Self.keys))
        #expect(
            try await search.suggestions(for: "John s")
                == ["johnson", "John Smith", "johns", "John Stewart", "Jahns"])
        // One word: no full-text read.
        #expect(
            try await search.suggestions(for: "johns") == [
                "johnson", "John Smith", "johns", "Jahns",
            ])
        #expect(try await search.suggestions(for: " '- ").isEmpty)
    }

    @Test
    internal func `REQ-SRCH-1 before the key list loads, suggestions are the prefix read's`()
        async throws
    {
        let reader = StubReader([:], error: nil, keys: Self.keys)
        let search = SuggestionSearch(reader: reader, keyList: nil)
        #expect(try await search.suggestions(for: "joh") == ["johnson", "John Smith", "johns"])
        // No typo matches and no full-text matches until the list is in memory.
        #expect(try await search.suggestions(for: "jhon").isEmpty)
        let failing = SuggestionSearch(
            reader: StubReader([:], error: .damaged("read")), keyList: nil)
        await #expect(throws: DictionaryReadError.damaged("read")) {
            try await failing.suggestions(for: "joh")
        }
    }

    @Test
    internal func `D-237 on the fixture, a place's two keys and its context show once`()
        async throws
    {
        let (opened, list) = try await Self.fixture()
        let search = SuggestionSearch(reader: opened.reader, keyList: list)
        #expect(
            try await search.suggestions(for: "peabody ma")
                == ["Peabody, Massachusetts", "Peabody"])
        #expect(try await search.suggestions(for: "koch ed").first == "Ed Koch")
        #expect(
            try await search.suggestions(for: "worcetser") == [
                "Worcester", "Worcester, Massachusetts",
            ])
        #expect(try await search.suggestions(for: "ja").isEmpty)
        let the = try await search.suggestions(for: "th")
        #expect(the == ["the", "their", "theirs"])
    }
}
