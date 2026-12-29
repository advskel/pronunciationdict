import PronounceKit
import PronounceStore
import Testing

@testable import PronounceFlow

/// Tests of how many full-text matches the lookup reads of a query (REQ-FLOW-5, P-SRCH-14, D-521).
@Suite(.timeLimit(.minutes(1)))
internal struct LookupFullTextLimitTests {
    /// The most matches the lookup reads, as P-SRCH-14 has it.
    private static let limit = 500

    /// Entries that match a query without being named so.
    ///
    /// - Parameter count: How many.
    /// - Returns: The entries.
    /// - Throws: `EntryError` for a broken rule.
    private static func matches(_ count: Int) throws -> [Entry] {
        try (0..<count).map { place in
            try TestEntries.said("Match \(place)", .person, ["mætʃ"], "Someone \(place)")
        }
    }

    /// A reader of the stand-in dictionary that counts what its full-text reads ask for.
    ///
    /// - Parameters:
    ///   - matches: What every full-text read gives.
    ///   - keys: The search keys.
    /// - Returns: The reader.
    private static func reader(matches: [Entry], keys: [SearchKeyRow] = []) -> KeyListProbeReader {
        let stub = StubReader([:], error: nil, keys: keys, fullText: matches)
        return KeyListProbeReader(stub, failsKeyList: false, gate: nil)
    }

    /// What the lookup gives for a query.
    ///
    /// - Parameters:
    ///   - query: The query.
    ///   - reader: The reader.
    /// - Returns: The outcome.
    /// - Throws: `DictionaryReadError` when the stand-in cannot be read.
    private static func outcome(_ query: String, _ reader: KeyListProbeReader) async throws
        -> LookupOutcome
    {
        let keyList = KeyListLoader()
        await keyList.start(reading: reader)
        return try await Lookup(reader: reader, keyList: keyList)
            .outcome(for: query, correcting: true, turnedDown: [])
    }

    @Test(arguments: [
        (0, 0), (1, 1), (499, 499), (500, 500), (501, 500), (600, 500), (2_000, 500),
    ])
    internal func `REQ-FLOW-5 P-SRCH-14 D-521 the lookup reads at most 500 full-text matches`(
        available: Int, shown: Int
    ) async throws {
        #expect(FlowConstants.fullTextMatchesRead == Self.limit)
        let reader = Self.reader(matches: try Self.matches(available))
        let outcome = try await Self.outcome("alpha beta", reader)
        #expect(outcome.entries.count == shown)
        #expect(reader.fullTextLimits.first == Self.limit)
        #expect(reader.fullTextLimits.allSatisfy { $0 == Self.limit })
    }

    @Test
    internal func `REQ-FLOW-5 P-SRCH-14 D-521 a corrected word's second read takes 500 too`()
        async throws
    {
        // "peabdoy" is corrected to *Peabody*, and the read is made once more.
        let keys = ["massachusetts", "peabody"].map { key in
            SearchKeyRow(key: key, popularity: 100, display: key.capitalized, isListed: true)
        }
        let reader = Self.reader(matches: [], keys: keys)
        let outcome = try await Self.outcome("peabdoy massachusetts", reader)
        #expect(outcome.entries.isEmpty)
        #expect(reader.fullTextLimits == [Self.limit, Self.limit])
    }

    @Test
    internal func `REQ-FLOW-5 P-SRCH-14 D-521 a query with one match asks for the same limit`()
        async throws
    {
        let reader = Self.reader(matches: try Self.matches(1))
        let outcome = try await Self.outcome("alpha beta", reader)
        #expect(outcome.entries.map(\.spelling) == ["Match 0"])
        #expect(reader.fullTextLimits == [Self.limit])
    }
}
