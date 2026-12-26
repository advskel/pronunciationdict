import PronounceKit
import PronounceStore
import Testing

@testable import PronounceFlow

/// Tests of the suggestions for the text typed so far (`07` §2, REQ-SRCH-1, REQ-SRCH-2).
@Suite(.timeLimit(.minutes(1)))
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
    internal func `P-SRCH-2 at most eight suggestions show, the best first`() async throws {
        // R3-34: twelve keys start with "wor", ten more are one letter from it.
        let starts = (0..<12).map { index in
            SearchKeyRow(
                key: "wor\(index + 10)", popularity: 100 + index, display: "wor\(index + 10)")
        }
        let near = (0..<10).map { index in
            SearchKeyRow(key: "wxr\(index + 10)", popularity: 50, display: "wxr\(index + 10)")
        }
        let rows = (starts + near).sorted { $0.key < $1.key }
        let search = SuggestionSearch(
            reader: StubReader([:], error: nil, keys: rows), keyList: try Self.loaded(rows))
        let prefixes = try await search.suggestions(for: "wor")
        #expect(prefixes.count == FlowConstants.suggestionCount)
        #expect(FlowConstants.suggestionCount == 8)
        // The most popular eight of the twelve.
        #expect(prefixes == (14...21).reversed().map { "wor\($0)" })
        // Two true prefixes, then typo matches up to eight in all.
        let mixed = try await search.suggestions(for: "wor2")
        #expect(mixed.prefix(2) == ["wor21", "wor20"])
        #expect(mixed.count == FlowConstants.suggestionCount)
        // Before the list loads, the prefix read gives at most eight too.
        let early = SuggestionSearch(reader: StubReader([:], error: nil, keys: rows), keyList: nil)
        #expect(try await early.suggestions(for: "wor").count == FlowConstants.suggestionCount)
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

    @Test
    internal func `D-404 names the list leaves out rank with the listed keys, typos aside`()
        async throws
    {
        let rows =
            Self.keys + [
                SearchKeyRow(key: "johnsa", popularity: 70, display: "Johnsa", isListed: false)
            ]
        let reader = StubReader([:], error: nil, keys: rows)
        let search = SuggestionSearch(
            reader: reader, keyList: try Self.loaded(rows.filter(\.isListed)))
        #expect(
            try await search.suggestions(for: "johns") == [
                "johnson", "Johnsa", "John Smith", "johns", "Jahns",
            ])
        // A typo finds only listed keys: "jonsa" is one letter from *Johnsa*.
        #expect(try await search.suggestions(for: "jonsa").contains("Johnsa") == false)
    }

    @Test
    internal func `REQ-SRCH-2 rare names fill the places that nothing else takes`() async throws {
        var reader = StubReader([:], error: nil, keys: Self.keys)
        reader.rare = ["Johnsa", "Johnsb"].map { name in
            SearchKeyRow(key: name.lowercased(), popularity: 79, display: name, isListed: false)
        }
        let search = SuggestionSearch(reader: reader, keyList: try Self.loaded(Self.keys))
        // They follow what begins so, however popular, and come before what needs an edit.
        let few = try await search.suggestions(for: "johns")
        #expect(few.firstIndex(of: "Johnsa") == few.firstIndex(of: "johns").map { $0 + 1 })
        #expect(few.contains("Johnsb"))
        #expect(few.count <= FlowConstants.suggestionCount)
        // Eight others that begin so leave no place.
        let many = (0..<FlowConstants.suggestionCount).map { number in
            SearchKeyRow(key: "johnsx\(number)", popularity: 1, display: "Johnsx\(number)")
        }
        reader = StubReader([:], error: nil, keys: many)
        reader.rare = [
            SearchKeyRow(key: "johnsa", popularity: 79, display: "Johnsa", isListed: false)
        ]
        let full = SuggestionSearch(reader: reader, keyList: try Self.loaded(many))
        #expect(try await !full.suggestions(for: "johns").contains("Johnsa"))
    }

    @Test
    internal func `REQ-IDX-5 an unlisted word is found whole and by its beginning, not by a typo`()
        async throws
    {
        // D-446: a rare headword is a `word`, not a name.
        let rows = [
            SearchKeyRow(key: "vexillum", popularity: 1, display: "vexillum", isListed: false)
        ]
        let entry = try TestEntries.said("vexillum", .word, ["vɛkˈsɪləm"])
        let reader = StubReader(["vexillum": [entry]], error: nil, keys: rows)
        let keyList = KeyListLoader()
        await keyList.start(reading: reader)
        let search = SuggestionSearch(reader: reader, keyList: await keyList.finished())
        #expect(try await search.suggestions(for: "vexi") == ["vexillum"])
        #expect(try await search.suggestions(for: "vexilum").isEmpty)
        let lookup = Lookup(reader: reader, keyList: keyList)
        let whole = try await lookup.outcome(for: "vexillum", correcting: true, turnedDown: [])
        #expect(whole.entries == [entry])
        let typo = try await lookup.outcome(for: "vexilum", correcting: true, turnedDown: [])
        #expect(typo.entries.isEmpty && typo.correction == nil && typo.didYouMean.isEmpty)
    }

    @Test
    internal func `REQ-SRCH-2 a full-text match of a fictional entry shows its spelling (D-423)`()
        async throws
    {
        let hunter = try TestEntries.said(
            "Van Helsing", .fiction, ["væn ˈhɛlsɪŋ"], "Dracula")
        let person = try TestEntries.said(
            "Helsing", .person, ["ˈhɛlsɪŋ"], "Van Helsing Smith")
        let reader = StubReader([:], error: nil, keys: [], fullText: [hunter, person])
        let search = SuggestionSearch(reader: reader, keyList: try Self.loaded([]))
        #expect(
            try await search.suggestions(for: "van hels") == ["Van Helsing", "Van Helsing Smith"])
    }
}
