import PronounceKit
import Testing

@testable import PronounceFlow

/// Tests of which entry a phrase takes for each of its words (`07` §3, REQ-WF-5, D-418).
@Suite(.timeLimit(.minutes(1)))
internal struct LookupPhraseTests {
    /// A stand-in dictionary: *nice* and *job*, each a word and a surname said otherwise, Bill,
    /// whose name comes before the word, *house*, Kline, whose key *k-line* has too, and the
    /// entries under the keys of *luca's* and *levi's*.
    ///
    /// - Returns: The reader.
    /// - Throws: `EntryError` for a broken rule.
    private static func reader() throws -> StubReader {
        try StubReader(
            [
                "bill": [
                    TestEntries.said("Bill", .name, ["bɪl"]),
                    TestEntries.said("bill", .word, ["bɪl"]),
                ],
                "house": [TestEntries.said("house", .word, ["haʊs"])],
                "job": [
                    TestEntries.said("job", .word, ["dʒɑb"]),
                    TestEntries.said("Job", .name, ["dʒoʊb"]),
                ],
                "kline": [
                    TestEntries.said("k-line", .word, ["ˈkeɪˌlaɪn"]),
                    TestEntries.said("Kline", .name, ["klaɪn"]),
                ],
                "levi": [TestEntries.said("Levi", .name, ["ˈliˌvaɪ"])],
                "levis": [
                    TestEntries.said("Levis", .name, ["ˈlɛvɪs"]),
                    TestEntries.said("Levi's", .brand, ["ˈlivaɪz"]),
                ],
                "luca": [TestEntries.said("Luca", .name, ["ˈlukə"])],
                "lucas": [TestEntries.said("Lucas", .name, ["ˈlukəs"])],
                "nice": [
                    TestEntries.said("Nice", .place, ["nis"], "Nice, France"),
                    TestEntries.said("Nice", .name, ["nis"]),
                    TestEntries.said("nice", .word, ["naɪs"]),
                ],
            ],
            error: nil
        )
    }

    /// What the lookup builds for a phrase.
    ///
    /// - Parameter query: The phrase.
    /// - Returns: The entry's kind, what it was built from, and its first pronunciation.
    /// - Throws: An issue when nothing is built.
    private static func built(_ query: String) async throws -> [String] {
        let outcome = try await Lookup(reader: reader(), keyList: nil).outcome(
            for: query, correcting: true, turnedDown: [])
        let entry = try #require(outcome.entries.first)
        return [entry.kind.code, entry.detail ?? "", entry.pronunciations.first?.ipa ?? ""]
    }

    @Test
    internal func `REQ-WF-5 a word in small letters is the everyday word, not the surname`()
        async throws
    {
        #expect(try await Self.built("nice job") == ["word", "from nice + job", "ˈnaɪs ˈdʒɑb"])
        // A sign beside a word is no part of it.
        #expect(try await Self.built("(nice job?)") == ["word", "from nice + job", "ˈnaɪs ˈdʒɑb"])
        // Without an entry in small letters, the first plain entry stands; and beside a word that
        // is only a name, the other is said as a name too (D-517).
        #expect(
            try await Self.built("luca job") == ["name", "from Luca + Job", "ˈlukə ˈdʒoʊb"])
    }

    @Test
    internal func `REQ-WF-5 another word is the first plain entry, of the main kind`()
        async throws
    {
        // The word is Job's main kind, and the name Nice's here; a place with a context is none.
        #expect(try await Self.built("Nice Job") == ["name", "from Nice + job", "ˈnis ˈdʒɑb"])
        #expect(try await Self.built("Bill Job") == ["name", "from Bill + job", "ˈbɪl ˈdʒɑb"])
        #expect(try await Self.built("bill job") == ["word", "from bill + job", "ˈbɪl ˈdʒɑb"])
    }

    @Test
    internal func `REQ-WF-5 an entry spelled as typed comes before one spelled another way`()
        async throws
    {
        let kline = ["name", "from Kline + job", "ˈklaɪn ˈdʒɑb"]
        #expect(try await Self.built("kline job") == kline)
        #expect(try await Self.built("Kline Job") == kline)
        #expect(
            try await Self.built("k-line job") == ["word", "from k-line + job", "ˈkeɪˌlaɪn ˈdʒɑb"])
    }

    @Test
    internal func `REQ-WF-5 a possessive in a phrase is what it is alone (luca's house)`()
        async throws
    {
        #expect(
            try await Self.built("luca's house") == [
                "name", "from luca's + house", "ˈlukəz ˈhaʊs",
            ])
        // R6-32: also with a sign after it.
        #expect(
            try await Self.built("house, Luca's?") == [
                "name", "from house + Luca's", "ˈhaʊs ˈlukəz",
            ])
        // An entry spelled with the apostrophe answers it alone, and so here.
        #expect(
            try await Self.built("levi's house") == [
                "word", "from Levi's + house", "ˈlivaɪz ˈhaʊs",
            ])
        // Without the apostrophe it is the other name.
        #expect(
            try await Self.built("lucas house") == ["name", "from Lucas + house", "ˈlukəs ˈhaʊs"])
    }
}
