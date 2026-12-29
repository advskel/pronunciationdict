import Testing

@testable import PronounceFlow

/// Tests of a place that is found by the start of its state (REQ-FLOW-11, D-91, D-521).
@Suite(.timeLimit(.minutes(1)))
internal struct LookupPlaceTests {
    /// An entry of the stand-in dictionary.
    private typealias Item = StandInDictionary.Item

    /// The place, spelled with a later word of its name, and a person whose context has its words.
    private static let items = [
        Item(.place, "Lauderdale", "ˈlɔdɚˌdeɪl", in: "Fort Lauderdale, Florida"),
        Item(.person, "Smith", "smɪθ", in: "John Smith of Fort Lauderdale, Florida"),
    ]

    /// The spellings the lookup gives for a query, its full-text read matching as the
    /// dictionary's does.
    ///
    /// - Parameter query: The query.
    /// - Returns: The spellings of its entries.
    /// - Throws: An error of the stand-in.
    private static func spellings(_ query: String) async throws -> [String] {
        let reader = WordPrefixReader(keys: [], entries: try items.map { try $0.entry() })
        let keyList = KeyListLoader()
        await keyList.start(reading: reader)
        return try await Lookup(reader: reader, keyList: keyList)
            .outcome(for: query, correcting: true, turnedDown: []).entries.map(\.spelling)
    }

    @Test(arguments: [
        "fort lauderdale flor", "fort lauderdale fl", "Fort Lauderdale Flor", "fort lauderdale f",
    ])
    internal func `REQ-FLOW-11 D-521 a place spelled by a later word is found by its state`(
        query: String
    ) async throws {
        // The person's context has every word too, and is no place.
        #expect(try await Self.spellings(query) == ["Lauderdale"])
    }

    @Test(arguments: ["fort lauderdale texas", "fort lauderdale flx", "fort lauderdale tex"])
    internal func `REQ-FLOW-11 D-521 a place is not found by a word that is none of its state's`(
        query: String
    ) async throws {
        #expect(try await Self.spellings(query).isEmpty)
    }

    @Test
    internal func `REQ-FLOW-11 D-521 a word of the name alone finds the entries that have it`()
        async throws
    {
        // Only the place's own words and the start of its state make it the one answer.
        #expect(try await Self.spellings("fort lauderdale") == ["Lauderdale"])
        #expect(try await Self.spellings("lauderdale flor") == ["Lauderdale"])
        #expect(try await Self.spellings("john smith") == ["Smith"])
    }
}
