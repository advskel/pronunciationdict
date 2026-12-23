import PronounceKit
import PronounceStore
import Testing

@testable import PronounceFlow

/// Tests of step 1 of the lookup (`07` §1, REQ-FLOW-4, D-127, D-207).
@Suite(.timeLimit(.minutes(1)))
internal struct ExactLookupTests {
    /// The entries a query finds in the fixture dictionary.
    ///
    /// - Parameter query: The query.
    /// - Returns: Each entry as its spelling and kind code.
    /// - Throws: An error if the fixture cannot be read.
    private static func found(_ query: String) async throws -> [String] {
        let dictionary = try await FixtureDictionary.opened()
        return try await ExactLookup(reader: dictionary.reader).entries(for: query).map { entry in
            "\(entry.spelling) \(entry.kind.code)"
        }
    }

    @Test
    internal func `REQ-FLOW-4 a word is found by its key`() async throws {
        #expect(try await Self.found("lead") == ["lead word"])
        #expect(try await Self.found(" LEAD ") == ["lead word"])
    }

    @Test
    internal func `REQ-FLOW-4 several entries come in sort order`() async throws {
        #expect(try await Self.found("peabody") == ["Peabody name", "Peabody place"])
        #expect(try await Self.found("Peabody, MA") == ["Peabody place"])
    }

    @Test
    internal func `REQ-FLOW-4 a word the dictionary lacks finds nothing`() async throws {
        #expect(try await Self.found("blorptastic").isEmpty)
    }

    @Test
    internal func `REQ-FLOW-10 a word typed without an apostrophe shows its possessive after it`()
        async throws
    {
        let people = try TestEntries.entry(
            "Karens", .language, [TestEntries.american("kəˈɹɛnz", ["misaki_gold"])])
        let karens = try TestEntries.entry(
            "Karen's", .name, [TestEntries.american("ˈkɛɹənz", ["cmudict"])])
        // The merge keeps only a possessive that is another word (REQ-MRG-11), and `sort` has it
        // first here.
        let lookup = ExactLookup(reader: StubReader(["karens": [karens, people]], error: nil))
        #expect(
            try await lookup.entries(for: "karens").map(\.spelling) == ["Karens", "Karen's"])
        #expect(
            try await lookup.entries(for: "karen's").map(\.spelling) == ["Karen's", "Karens"])
    }

    @Test
    internal func `REQ-FLOW-2 a query with an empty search key finds nothing`() async throws {
        let reader = StubReader([:], error: .database("must not be read"))
        #expect(try await ExactLookup(reader: reader).entries(for: "' . -").isEmpty)
        #expect(try await ExactLookup(reader: reader).entries(for: "").isEmpty)
    }

    @Test
    internal func `D-127 an entry spelled as typed comes first, even a specific one`() async throws
    {
        let word = try TestEntries.entry(
            "new-york", .word, [TestEntries.american("ˈnuˈjɔɹk", ["cmudict"])])
        let place = try TestEntries.entry(
            "New York",
            .place,
            [TestEntries.american("ˌnuˈjɔɹk", ["wikipedia"])],
            context: "New York, New York",
            detail: nil
        )
        // The reader gives `sort` order: the word, then the place.
        let lookup = ExactLookup(reader: StubReader(["newyork": [word, place]], error: nil))
        #expect(try await lookup.entries(for: "New York") == [place, word])
        #expect(try await lookup.entries(for: "new-york") == [word, place])
        #expect(try await lookup.entries(for: "newyork") == [word, place])
        // R1-28: spaces around the query do not stop it being spelled as typed.
        #expect(try await lookup.entries(for: " New York\u{00A0}") == [place, word])
    }

    @Test
    internal func `D-207 a word in capitals only and the small-letter word each have a card`()
        async throws
    {
        // D-189: the merge keeps SOB and sob apart, two `word` entries of one key. The reader
        // gives `sort` order, which puts small letters first (REQ-IDX-3).
        let initialism = try TestEntries.entry(
            "SOB", .word, [TestEntries.american("ˌɛsoʊˈbi", ["wikipedia"])])
        let word = try TestEntries.entry(
            "sob", .word, [TestEntries.american("sɑb", ["misaki_gold"])])
        let lookup = ExactLookup(reader: StubReader(["sob": [word, initialism]], error: nil))
        // D-127, D-277: both are spelled as typed, ignoring case; for a query with a capital the
        // one spelled exactly so comes first, else they keep `sort` order. They share no
        // sound, so neither is on the other's card (REQ-UI-9).
        for (query, order) in [
            ("sob", [word, initialism]), ("SOB", [initialism, word]), ("Sob", [word, initialism]),
        ] {
            let entries = try await lookup.entries(for: query)
            #expect(entries == order)
            let cards = CardBuilder(sources: TestEntries.sources)
                .cards(for: [word, initialism], typed: query)
            #expect(cards.map(\.spelling) == order.map(\.spelling))
            #expect(cards.map(\.kinds) == [[.word], [.word]])
            #expect(
                cards.map { $0.pronunciations.map(\.ipa) }
                    == order.map { $0.pronunciations.map(\.ipa) })
        }
    }

    @Test
    internal func `D-277 exactly as typed comes before as typed ignoring case, then the rest`()
        async throws
    {
        let capitals = try TestEntries.entry(
            "START", .word, [TestEntries.american("stɑt", ["cmudict"])])
        let plain = try TestEntries.entry(
            "start", .word, [TestEntries.american("stɑɹt", ["cmudict"])])
        let other = try TestEntries.entry(
            "St. Art", .name, [TestEntries.american("ˈseɪnt ˈɑɹt", ["cmudict"])])
        // The reader gives `sort` order: small letters first.
        let lookup = ExactLookup(
            reader: StubReader(["start": [other, plain, capitals]], error: nil))
        #expect(try await lookup.entries(for: "start") == [plain, capitals, other])
        #expect(try await lookup.entries(for: "START") == [capitals, plain, other])
        #expect(try await lookup.entries(for: "st. art") == [other, plain, capitals])
        #expect(try await lookup.entries(for: "St. Art") == [other, plain, capitals])
    }

    @Test
    internal func `REQ-UI-16 a failed read is thrown`() async {
        let lookup = ExactLookup(reader: StubReader([:], error: .damaged("row")))
        await #expect(throws: DictionaryReadError.damaged("row")) {
            try await lookup.entries(for: "lead")
        }
    }
}
